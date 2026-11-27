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
  description = "Azure region for the cluster and the database."
  type        = string
  default     = "eastus"
}

variable "kubernetes_version" {
  description = "Kubernetes version, pinned (az aks get-versions -l eastus lists what AKS offers)."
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
  description = "Database size: the smallest burstable one is enough for a lab."
  type        = string
  default     = "B_Standard_B1ms"
}

variable "assign_subnet_role" {
  description = "Give the cluster Network Contributor on its subnet. Needs Owner or User Access Administrator; set false if you lack it."
  type        = bool
  default     = true
}
