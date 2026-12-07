output "vm_id" {
  description = "Resource ID of the Windows Virtual Machine."
  value       = azurerm_windows_virtual_machine.this.id
}

output "vm_name" {
  description = "Name of the Windows Virtual Machine."
  value       = azurerm_windows_virtual_machine.this.name
}

output "vm_private_ip" {
  description = "Private IP address of the VM NIC (dynamically assigned)."
  value       = azurerm_network_interface.this.private_ip_address
}

output "vm_public_ip" {
  description = "Public IP address for RDP access. Restrict to your IP via the NSG."
  value       = azurerm_public_ip.this.ip_address
}

output "nic_id" {
  description = "Resource ID of the Network Interface Card."
  value       = azurerm_network_interface.this.id
}

output "pip_id" {
  description = "Resource ID of the Public IP address."
  value       = azurerm_public_ip.this.id
}
