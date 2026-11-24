# =============================================================================
# ZR2 lab — the Docker host (your own zrok instance, M05 to M10)
#
# ONE Ubuntu VM that runs the official zrok compose project. It joins the persistent lab resource group and
# network that the M02 peer module created (rg-zrok-lab-eus-01, vnet-zrok-lab-eus-01), so apply that one first.
#
# Inbound, and nothing else:
#   443/tcp  from any   Caddy: the zrok API, the public shares, the OpenZiti admin site (HTTPS)
#   3022/tcp from any   the OpenZiti router (direct TLS)
#   22/tcp   from allowed_ssh_cidr
#   1280/tcp from any   only when open_controller_port = true (the OpenZiti controller)
# The database, RabbitMQ and the zrok API's own port stay inside the server.
#
# IaC builds the machine only; Docker and zrok are installed by hand in the lab.
# Design: zr2-zero-trust-dev architecture/LLD_zr2_architecture.md §1.1, §4.1.
# =============================================================================

terraform {
  required_version = ">= 1.6.0"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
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
    module       = "m05"
    role         = "docker"
    env          = "lab"
    owner        = var.owner
    autoteardown = "true"
  }
}

# The resource group and network come from the M02 peer module.
data "azurerm_resource_group" "lab" {
  name = "rg-zrok-lab-eus-01"
}

data "azurerm_virtual_network" "lab" {
  name                = "vnet-zrok-lab-eus-01"
  resource_group_name = data.azurerm_resource_group.lab.name
}

resource "azurerm_subnet" "docker" {
  name                 = "snet-docker-eus-01"
  resource_group_name  = data.azurerm_resource_group.lab.name
  virtual_network_name = data.azurerm_virtual_network.lab.name
  address_prefixes     = ["10.60.1.0/24"]
}

resource "azurerm_network_security_group" "docker" {
  name                = "nsg-zrok-docker-eus-01"
  location            = data.azurerm_resource_group.lab.location
  resource_group_name = data.azurerm_resource_group.lab.name
  tags                = local.common_tags

  security_rule {
    name                       = "AllowSSHFromYou"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "22"
    source_address_prefix      = var.allowed_ssh_cidr
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "AllowHTTPS"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "443"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "AllowZitiRouter"
    priority                   = 120
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "3022"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  dynamic "security_rule" {
    for_each = var.open_controller_port ? [1] : []
    content {
      name                       = "AllowZitiController"
      priority                   = 130
      direction                  = "Inbound"
      access                     = "Allow"
      protocol                   = "Tcp"
      source_port_range          = "*"
      destination_port_range     = "1280"
      source_address_prefix      = "*"
      destination_address_prefix = "*"
    }
  }
}

resource "azurerm_subnet_network_security_group_association" "docker" {
  subnet_id                 = azurerm_subnet.docker.id
  network_security_group_id = azurerm_network_security_group.docker.id
}

# Static, so the DNS record *.zrok.<your-domain> stays valid while the VM is deallocated.
# No Azure DNS label: the server is reached by your own domain.
resource "azurerm_public_ip" "docker" {
  name                = "pip-zrok-docker-eus-01"
  location            = data.azurerm_resource_group.lab.location
  resource_group_name = data.azurerm_resource_group.lab.name
  allocation_method   = "Static"
  sku                 = "Standard"
  tags                = local.common_tags
}

resource "azurerm_network_interface" "docker" {
  name                = "nic-zrok-docker-eus-01"
  location            = data.azurerm_resource_group.lab.location
  resource_group_name = data.azurerm_resource_group.lab.name
  tags                = local.common_tags

  ip_configuration {
    name                          = "primary"
    subnet_id                     = azurerm_subnet.docker.id
    private_ip_address_allocation = "Static"
    private_ip_address            = "10.60.1.10"
    public_ip_address_id          = azurerm_public_ip.docker.id
  }
}

resource "azurerm_linux_virtual_machine" "docker" {
  name                  = "vm-zrok-docker-lab-eus-01"
  computer_name         = "zrok-docker"
  location              = data.azurerm_resource_group.lab.location
  resource_group_name   = data.azurerm_resource_group.lab.name
  size                  = var.vm_size
  admin_username        = var.admin_username
  network_interface_ids = [azurerm_network_interface.docker.id]
  tags                  = local.common_tags

  admin_ssh_key {
    username   = var.admin_username
    public_key = var.ssh_public_key
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "StandardSSD_LRS"
    disk_size_gb         = var.os_disk_gb
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server"
    version   = "latest"
  }
}
