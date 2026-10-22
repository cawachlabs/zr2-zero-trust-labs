# =============================================================================
# ZR2 lab — the peer VM ("the second machine")
#
# ONE small Ubuntu VM that plays the second computer: it accesses your private shares (M02), runs the
# zrok agent as a user service (M04), and plays a teammate or partner in the capstone (M11).
# It lives in the persistent lab resource group, which the M06 Docker host joins later; the M05 Linux VM
# and the M09 AKS cluster each get their own throwaway group.
#
# Only SSH is open, from allowed_ssh_cidr. zrok needs no inbound port: the VM only reaches out.
# IaC builds the machine only; zrok is installed and enabled by hand in the lab.
# Design: zr2-zero-trust-dev architecture/LLD_zr2_architecture.md §1.1, §2.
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
    module       = "m02"
    role         = "peer"
    env          = "lab"
    owner        = var.owner
    autoteardown = "true"
  }
}

resource "azurerm_resource_group" "lab" {
  name     = "rg-zrok-lab-eus-01"
  location = var.location
  tags     = local.common_tags
}

resource "azurerm_virtual_network" "lab" {
  name                = "vnet-zrok-lab-eus-01"
  location            = azurerm_resource_group.lab.location
  resource_group_name = azurerm_resource_group.lab.name
  address_space       = ["10.60.0.0/16"]
  tags                = local.common_tags
}

resource "azurerm_subnet" "peer" {
  name                 = "snet-peer-eus-01"
  resource_group_name  = azurerm_resource_group.lab.name
  virtual_network_name = azurerm_virtual_network.lab.name
  address_prefixes     = ["10.60.4.0/24"]
}

resource "azurerm_network_security_group" "peer" {
  name                = "nsg-zrok-peer-eus-01"
  location            = azurerm_resource_group.lab.location
  resource_group_name = azurerm_resource_group.lab.name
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
}

resource "azurerm_subnet_network_security_group_association" "peer" {
  subnet_id                 = azurerm_subnet.peer.id
  network_security_group_id = azurerm_network_security_group.peer.id
}

resource "azurerm_public_ip" "peer" {
  name                = "pip-zrok-peer-eus-01"
  location            = azurerm_resource_group.lab.location
  resource_group_name = azurerm_resource_group.lab.name
  allocation_method   = "Static"
  sku                 = "Standard"
  domain_name_label   = "peer-${var.dns_prefix}"
  tags                = local.common_tags
}

resource "azurerm_network_interface" "peer" {
  name                = "nic-zrok-peer-eus-01"
  location            = azurerm_resource_group.lab.location
  resource_group_name = azurerm_resource_group.lab.name
  tags                = local.common_tags

  ip_configuration {
    name                          = "primary"
    subnet_id                     = azurerm_subnet.peer.id
    private_ip_address_allocation = "Static"
    private_ip_address            = "10.60.4.10"
    public_ip_address_id          = azurerm_public_ip.peer.id
  }
}

resource "azurerm_linux_virtual_machine" "peer" {
  name                  = "vm-zrok-peer-lab-eus-01"
  computer_name         = "zrok-peer"
  location              = azurerm_resource_group.lab.location
  resource_group_name   = azurerm_resource_group.lab.name
  size                  = var.vm_size
  admin_username        = var.admin_username
  network_interface_ids = [azurerm_network_interface.peer.id]
  tags                  = local.common_tags

  admin_ssh_key {
    username   = var.admin_username
    public_key = var.ssh_public_key
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server"
    version   = "latest"
  }
}
