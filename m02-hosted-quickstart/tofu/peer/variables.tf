variable "subscription_id" {
  description = "Azure subscription that hosts the lab."
  type        = string
}

variable "owner" {
  description = "Your name, for the owner tag."
  type        = string
}

variable "dns_prefix" {
  description = "A short prefix that makes your Azure DNS name unique: the VM is peer-<dns_prefix>.<region>.cloudapp.azure.com."
  type        = string
}

variable "ssh_public_key" {
  description = "Your SSH public key (the contents of your .pub file)."
  type        = string
}

variable "allowed_ssh_cidr" {
  description = "Who may SSH to the VM: your public IP followed by /32. Nothing else is opened."
  type        = string
}

variable "location" {
  description = "Azure region for the lab."
  type        = string
  default     = "eastus"
}

variable "vm_size" {
  description = "VM size. The peer only runs the zrok2 client and the agent."
  type        = string
  default     = "Standard_B1s"
}

variable "admin_username" {
  description = "Admin user on the VM."
  type        = string
  default     = "azureuser"
}
