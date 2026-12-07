output "vnet_id" {
  description = "Resource ID of the Virtual Network."
  value       = azurerm_virtual_network.this.id
}

output "vnet_name" {
  description = "Name of the Virtual Network."
  value       = azurerm_virtual_network.this.name
}

output "vm_subnet_id" {
  description = "Resource ID of the VM subnet."
  value       = azurerm_subnet.vm.id
}

output "vm_subnet_name" {
  description = "Name of the VM subnet."
  value       = azurerm_subnet.vm.name
}

output "pe_subnet_id" {
  description = "Resource ID of the Private Endpoint subnet."
  value       = azurerm_subnet.private_endpoint.id
}

output "pe_subnet_name" {
  description = "Name of the Private Endpoint subnet."
  value       = azurerm_subnet.private_endpoint.name
}
