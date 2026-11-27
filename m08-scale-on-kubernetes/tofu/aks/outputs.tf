output "credentials_command" {
  description = "Writes the cluster's credentials into your kubeconfig (kubectl and helm then reach it)."
  value       = "az aks get-credentials --resource-group ${azurerm_resource_group.aks.name} --name ${azurerm_kubernetes_cluster.aks.name} --overwrite-existing"
}

output "db_host" {
  description = "The database's private name: reachable only from inside the cluster's network."
  value       = azurerm_postgresql_flexible_server.db.fqdn
}

output "db_user" {
  description = "The database user the zrok chart connects as."
  value       = azurerm_postgresql_flexible_server.db.administrator_login
}

output "db_password" {
  description = "The database password. Never printed: the lab reads it with `tofu output -raw db_password` straight into a Kubernetes Secret."
  value       = random_password.db.result
  sensitive   = true
}
