# ---------------------------------------------------------------------------
# Private DNS Zone for Azure Blob Storage private link
# The zone name must be exactly "privatelink.blob.core.windows.net"
# so Azure's internal CNAME chain resolves correctly.
# ---------------------------------------------------------------------------
resource "azurerm_private_dns_zone" "this" {
  name                = var.dns_zone_name
  resource_group_name = var.resource_group_name
  tags                = var.tags
}

# ---------------------------------------------------------------------------
# Virtual Network Link — enables VMs inside the VNet to use this DNS zone
# for private name resolution without any custom DNS server configuration.
# ---------------------------------------------------------------------------
resource "azurerm_private_dns_zone_virtual_network_link" "this" {
  name                  = "vnetlink-${var.vnet_name}"
  resource_group_name   = var.resource_group_name
  private_dns_zone_name = azurerm_private_dns_zone.this.name
  virtual_network_id    = var.vnet_id

  # Auto-registration is for VM hostnames; keep false for PE DNS zones.
  registration_enabled = false

  tags = var.tags
}

# NOTE: The DNS Zone Group is configured as a nested block inside the
# azurerm_private_endpoint resource (in the private-endpoint module).
# azurerm_private_dns_zone_group does not exist as a standalone resource
# in the AzureRM provider 3.x — the private_dns_zone_group block inside
# azurerm_private_endpoint is the correct approach.
