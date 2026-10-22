output "peer_fqdn" {
  description = "The peer VM's public DNS name (used only for SSH)."
  value       = azurerm_public_ip.peer.fqdn
}

output "ssh_command" {
  description = "Connect to the peer VM."
  value       = "ssh ${var.admin_username}@${azurerm_public_ip.peer.fqdn}"
}
