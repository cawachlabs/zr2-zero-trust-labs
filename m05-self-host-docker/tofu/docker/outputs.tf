output "public_ip" {
  description = "The server's public IP: point the wildcard DNS record *.zrok.<your-domain> at it."
  value       = azurerm_public_ip.docker.ip_address
}

output "ssh_command" {
  description = "Connect to the Docker host."
  value       = "ssh ${var.admin_username}@${azurerm_public_ip.docker.ip_address}"
}
