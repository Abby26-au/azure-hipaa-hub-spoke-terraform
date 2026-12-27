output "firewall_private_ip" {
  description = "Both spoke route tables point here."
  value       = azurerm_firewall.hub.ip_configuration[0].private_ip_address
}

output "firewall_public_ip" {
  value = azurerm_public_ip.firewall.ip_address
}

output "bastion_name" {
  value = azurerm_bastion_host.hub.name
}

output "key_vault_uri" {
  value = azurerm_key_vault.hub.vault_uri
}

output "log_analytics_workspace" {
  value = azurerm_log_analytics_workspace.hub.name
}

output "resource_groups" {
  value = [
    azurerm_resource_group.hub.name,
    azurerm_resource_group.spoke1.name,
    azurerm_resource_group.spoke2.name,
  ]
}
