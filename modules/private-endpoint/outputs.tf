output "private_endpoint_id" {
  description = "Resource ID of the Private Endpoint."
  value       = azurerm_private_endpoint.this.id
}

output "private_endpoint_name" {
  description = "Name of the Private Endpoint."
  value       = azurerm_private_endpoint.this.name
}

output "private_ip_address" {
  description = "Private IP address assigned to the Private Endpoint NIC. This is the IP the VM uses to reach Blob storage."
  value       = azurerm_private_endpoint.this.private_service_connection[0].private_ip_address
}

output "dns_zone_group_id" {
  description = "Resource ID of the DNS Zone Group embedded in the Private Endpoint."
  value       = azurerm_private_endpoint.this.private_dns_zone_group[0].id
}
