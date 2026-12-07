output "private_dns_zone_id" {
  description = "Resource ID of the Private DNS Zone."
  value       = azurerm_private_dns_zone.this.id
}

output "private_dns_zone_name" {
  description = "Name of the Private DNS Zone."
  value       = azurerm_private_dns_zone.this.name
}

output "vnet_link_id" {
  description = "Resource ID of the Virtual Network link to the Private DNS Zone."
  value       = azurerm_private_dns_zone_virtual_network_link.this.id
}
