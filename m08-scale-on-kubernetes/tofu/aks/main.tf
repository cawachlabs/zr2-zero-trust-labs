# =============================================================================
# ZR2 lab — the Kubernetes phase (M08): a throwaway cluster and its database
#
# Its own resource group and network, so destroy removes all of it and nothing else (the Docker host of M05–M07 is
# not touched):
#   vnet-zrok-m08-eus2-01     10.62.0.0/16
#     snet-aks-eus2-01        10.62.1.0/24   the cluster's nodes (pods use a private overlay range)
#     snet-db-eus2-01         10.62.2.0/24   the database, delegated to Azure Database for PostgreSQL
#   aks-zrok-lab-eus2-01      two nodes, Azure CNI overlay, the API open only to allowed_api_cidr
#   psql-zrok-m08-eus2-<id>   PostgreSQL 16, private access only: no public address, reachable from this network
#
# Region: East US 2. Azure can close a region to new databases for a subscription ("Provisioning is restricted in this
# region") — East US is closed to ours. Check yours before you plan:
#   az postgres flexible-server list-skus --location eastus2 --query "[0].reason"
# An empty answer means the region is open. Another region: change var.location (the names here end in eus2).
#
# The zrok chart connects to PostgreSQL with sslmode=disable and has no setting to change it, so the database allows
# plain connections (require_secure_transport = off) — which is why it has no public address at all.
#
# IaC builds the cluster and the database only. Everything inside the cluster is installed by hand in the lab
# (helm, kubectl). AKS and the database cost money while they exist: `tofu destroy` after each session, and never
# stop the cluster instead (a stopped cluster's disks can be deleted by a subscription cleanup).
# Design: zr2-zero-trust-dev 08-scale-on-kubernetes/M08_design.md; architecture/LLD_zr2_architecture.md §7.
# =============================================================================

terraform {
  required_version = ">= 1.6.0"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.15"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

provider "azurerm" {
  features {}
  subscription_id = var.subscription_id
}

locals {
  common_tags = {
    project      = "zr2"
    module       = "m08"
    role         = "aks"
    env          = "lab"
    owner        = var.owner
    autoteardown = "true"
  }
}

resource "azurerm_resource_group" "aks" {
  name     = "rg-zrok-m08-aks-eus2-01"
  location = var.location
  tags     = local.common_tags
}

# =============================================================================
# Network
# =============================================================================

resource "azurerm_virtual_network" "aks" {
  name                = "vnet-zrok-m08-eus2-01"
  location            = azurerm_resource_group.aks.location
  resource_group_name = azurerm_resource_group.aks.name
  address_space       = ["10.62.0.0/16"]
  tags                = local.common_tags
}

resource "azurerm_subnet" "aks" {
  name                 = "snet-aks-eus2-01"
  resource_group_name  = azurerm_resource_group.aks.name
  virtual_network_name = azurerm_virtual_network.aks.name
  address_prefixes     = ["10.62.1.0/24"]
}

resource "azurerm_subnet" "db" {
  name                 = "snet-db-eus2-01"
  resource_group_name  = azurerm_resource_group.aks.name
  virtual_network_name = azurerm_virtual_network.aks.name
  address_prefixes     = ["10.62.2.0/24"]

  # Azure's database service adds this endpoint to the subnet itself; written here so a later plan never removes it.
  service_endpoint {
    service = "Microsoft.Storage"
  }

  delegation {
    name = "postgresql"
    service_delegation {
      name    = "Microsoft.DBforPostgreSQL/flexibleServers"
      actions = ["Microsoft.Network/virtualNetworks/subnets/join/action"]
    }
  }
}

# =============================================================================
# The cluster
# =============================================================================

resource "azurerm_kubernetes_cluster" "aks" {
  name                = "aks-zrok-lab-eus2-01"
  location            = azurerm_resource_group.aks.location
  resource_group_name = azurerm_resource_group.aks.name
  dns_prefix          = "aks-zrok-lab"
  kubernetes_version  = var.kubernetes_version
  sku_tier            = "Free"
  tags                = local.common_tags

  default_node_pool {
    name                        = "system"
    node_count                  = var.node_count
    vm_size                     = var.vm_size
    os_disk_size_gb             = 64
    vnet_subnet_id              = azurerm_subnet.aks.id
    temporary_name_for_rotation = "systemtmp"
    tags                        = local.common_tags

    upgrade_settings {
      max_surge = "10%"
    }
  }

  # Required since azurerm 5: Manual (the default) means the cluster's machines are the node pool written above.
  node_provisioning_profile {
    mode = "Manual"
  }

  identity {
    type = "SystemAssigned"
  }

  # Only your own address may reach the cluster's API (kubectl, helm).
  api_server_access_profile {
    authorized_ip_ranges = [var.allowed_api_cidr]
  }

  # Nodes take addresses from snet-aks-eus2-01, pods from a private overlay range; the service range is written out so
  # it can never overlap the network above.
  network_profile {
    network_plugin      = "azure"
    network_plugin_mode = "overlay"
    pod_cidr            = "10.244.0.0/16"
    service_cidr        = "10.0.0.0/16"
    dns_service_ip      = "10.0.0.10"
    load_balancer_sku   = "standard"
  }
}

# A cluster in your own subnet needs Network Contributor on it (AKS docs, "bring your own subnet"); `az aks create`
# adds it for you, OpenTofu has to say it. Needs Owner or User Access Administrator — otherwise assign_subnet_role = false.
resource "azurerm_role_assignment" "aks_subnet" {
  count                = var.assign_subnet_role ? 1 : 0
  scope                = azurerm_subnet.aks.id
  role_definition_name = "Network Contributor"
  principal_id         = azurerm_kubernetes_cluster.aks.identity[0].principal_id
}

# =============================================================================
# The database: Azure Database for PostgreSQL (Flexible Server), private access
# =============================================================================

# The server's name is global across Azure, so it ends with a short random part.
resource "random_string" "db" {
  length  = 6
  special = false
  upper   = false
}

# Letters and digits only: the password goes into a connection string.
resource "random_password" "db" {
  length  = 32
  special = false
}

resource "azurerm_private_dns_zone" "db" {
  name                = "zrok-m08.private.postgres.database.azure.com"
  resource_group_name = azurerm_resource_group.aks.name
  tags                = local.common_tags
}

resource "azurerm_private_dns_zone_virtual_network_link" "db" {
  name                = "link-zrok-m08-db"
  private_dns_zone_id = azurerm_private_dns_zone.db.id
  virtual_network_id  = azurerm_virtual_network.aks.id
  tags                = local.common_tags
}

resource "azurerm_postgresql_flexible_server" "db" {
  name                          = "psql-zrok-m08-eus2-${random_string.db.result}"
  location                      = azurerm_resource_group.aks.location
  resource_group_name           = azurerm_resource_group.aks.name
  version                       = "16"
  sku_name                      = var.db_sku
  storage_mb                    = 32768
  delegated_subnet_id           = azurerm_subnet.db.id
  private_dns_zone_id           = azurerm_private_dns_zone.db.id
  public_network_access_enabled = false
  administrator_login           = "zrok2"
  administrator_password        = random_password.db.result
  backup_retention_days         = 7
  zone                          = var.db_zone
  tags                          = local.common_tags

  depends_on = [azurerm_private_dns_zone_virtual_network_link.db]
}

# The zrok chart connects with sslmode=disable (no setting changes it), so plain connections must be allowed.
resource "azurerm_postgresql_flexible_server_configuration" "plain" {
  name      = "require_secure_transport"
  server_id = azurerm_postgresql_flexible_server.db.id
  value     = "off"
}

resource "azurerm_postgresql_flexible_server_database" "zrok2" {
  name      = "zrok2"
  server_id = azurerm_postgresql_flexible_server.db.id
  charset   = "UTF8"
  collation = "en_US.utf8"
}
