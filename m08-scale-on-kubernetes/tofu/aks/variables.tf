variable "subscription_id" {
  description = "Azure subscription that hosts the lab."
  type        = string
}

variable "owner" {
  description = "Your name, for the owner tag."
  type        = string
}

variable "allowed_api_cidr" {
  description = "Who may reach the cluster's API (kubectl, helm): your public IP followed by /32."
  type        = string
}

variable "location" {
  description = "Azure region for the cluster and the database. It must offer PostgreSQL Flexible Server to your subscription (East US does not offer it to ours)."
  type        = string
  default     = "eastus2"
}

variable "kubernetes_version" {
  description = "Kubernetes version, pinned (az aks get-versions -l eastus2 lists what AKS offers)."
  type        = string
  default     = "1.36.5"
}

variable "node_count" {
  description = "Nodes in the cluster. Two, so the scaled frontends spread over more than one machine."
  type        = number
  default     = 2
}

variable "vm_size" {
  description = "Node size. 2 vCPU and 8 GB, without the B-series CPU credits that would distort the autoscaler's load test."
  type        = string
  default     = "Standard_D2s_v5"
}

variable "db_sku" {
  description = "Database size: the smallest General Purpose one (2 vCPU). The burstable B1ms would do for a lab, but East US 2 refused it twice (SkuNotAvailable)."
  type        = string
  default     = "GP_Standard_D2ds_v5"
}

variable "db_zone" {
  description = "Availability zone for the database (1, 2 or 3). If the apply fails with SkuNotAvailable, try another zone or size."
  type        = string
  default     = "1"
}

variable "assign_subnet_role" {
  description = "Give the cluster Network Contributor on its subnet. Needs Owner or User Access Administrator; set false if you lack it."
  type        = bool
  default     = true
}
