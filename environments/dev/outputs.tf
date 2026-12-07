# =============================================================================
# Outputs — values surfaced after terraform apply
# =============================================================================

# ---------------------------------------------------------------------------
# Resource Group
# ---------------------------------------------------------------------------
output "resource_group_name" {
  description = "Name of the deployed Resource Group."
  value       = module.resource_group.name
}

output "resource_group_location" {
  description = "Azure region of the Resource Group."
  value       = module.resource_group.location
}

# ---------------------------------------------------------------------------
# Networking
# ---------------------------------------------------------------------------
output "vnet_id" {
  description = "Resource ID of the Virtual Network."
  value       = module.networking.vnet_id
}

output "vm_subnet_id" {
  description = "Resource ID of the VM subnet."
  value       = module.networking.vm_subnet_id
}

output "pe_subnet_id" {
  description = "Resource ID of the Private Endpoint subnet."
  value       = module.networking.pe_subnet_id
}

# ---------------------------------------------------------------------------
# Virtual Machine
# ---------------------------------------------------------------------------
output "vm_public_ip" {
  description = "Public IP address of the Windows VM. Use this for RDP access."
  value       = module.virtual_machine.vm_public_ip
}

output "vm_private_ip" {
  description = "Private IP address of the Windows VM NIC."
  value       = module.virtual_machine.vm_private_ip
}

output "rdp_connection_string" {
  description = "RDP connection string for the Windows VM."
  value       = "mstsc /v:${module.virtual_machine.vm_public_ip}"
}

# ---------------------------------------------------------------------------
# Storage Account
# ---------------------------------------------------------------------------
output "storage_account_name" {
  description = "Name of the deployed Storage Account."
  value       = module.storage_account.storage_account_name
}

output "primary_blob_endpoint" {
  description = "Primary Blob service endpoint. Use this in connectivity tests."
  value       = module.storage_account.primary_blob_endpoint
}

output "blob_container_name" {
  description = "Name of the Blob container."
  value       = module.storage_account.container_name
}

# ---------------------------------------------------------------------------
# Private Endpoint
# ---------------------------------------------------------------------------
output "private_endpoint_id" {
  description = "Resource ID of the Private Endpoint."
  value       = module.private_endpoint.private_endpoint_id
}

output "private_endpoint_ip" {
  description = "Private IP address assigned to the Private Endpoint NIC. DNS should resolve to this IP from inside the VM."
  value       = module.private_endpoint.private_ip_address
}

# ---------------------------------------------------------------------------
# Private DNS
# ---------------------------------------------------------------------------
output "private_dns_zone_name" {
  description = "Name of the Private DNS Zone."
  value       = module.private_dns.private_dns_zone_name
}

output "dns_zone_group_id" {
  description = "Resource ID of the Private DNS Zone Group (embedded in the Private Endpoint)."
  value       = module.private_endpoint.dns_zone_group_id
}

# ---------------------------------------------------------------------------
# Lab summary — print key info after apply
# ---------------------------------------------------------------------------
output "lab_summary" {
  description = "Quick-reference summary of key lab resource details."
  value       = <<-EOT
    ============================================================
    Azure Private Endpoint Lab — Deployment Summary
    ============================================================
    Resource Group  : ${module.resource_group.name}
    Region          : ${module.resource_group.location}
    ------------------------------------------------------------
    VM Public IP    : ${module.virtual_machine.vm_public_ip}
    VM Private IP   : ${module.virtual_machine.vm_private_ip}
    RDP Command     : mstsc /v:${module.virtual_machine.vm_public_ip}
    ------------------------------------------------------------
    Storage Account : ${module.storage_account.storage_account_name}
    Blob Endpoint   : ${module.storage_account.primary_blob_endpoint}
    Container       : ${module.storage_account.container_name}
    ------------------------------------------------------------
    PE Private IP   : ${module.private_endpoint.private_ip_address}
    DNS Zone        : ${module.private_dns.private_dns_zone_name}
    ============================================================
    Next Steps:
    1. RDP into the VM using the public IP above.
    2. Run scripts\dns-test.ps1 — DNS should resolve to PE Private IP.
    3. Run scripts\connectivity-test.ps1 — verify HTTPS over private path.
    4. Set storage_public_network_access_enabled = false in tfvars and re-apply.
    ============================================================
  EOT
}
