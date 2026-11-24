variable "subscription_id" {
  description = "Azure subscription that hosts the lab."
  type        = string
}

variable "owner" {
  description = "Your name, for the owner tag."
  type        = string
}

variable "ssh_public_key" {
  description = "Your SSH public key (the contents of your .pub file)."
  type        = string
}

variable "allowed_ssh_cidr" {
  description = "Who may SSH to the VM: your public IP followed by /32."
  type        = string
}

variable "open_controller_port" {
  description = "Open 1280/tcp (the OpenZiti controller) to the internet. zrok clients need it for every share."
  type        = bool
  default     = true
}

variable "location" {
  description = "Azure region for the Docker host."
  type        = string
  default     = "eastus"
}

variable "vm_size" {
  description = "VM size. 2 vCPU and 8 GB run the whole compose project."
  type        = string
  default     = "Standard_B2ms"
}

variable "os_disk_gb" {
  description = "OS disk size in GB. Docker images and the volumes (database, OpenZiti) live on it."
  type        = number
  default     = 64
}

variable "admin_username" {
  description = "Admin user on the VM."
  type        = string
  default     = "azureuser"
}
