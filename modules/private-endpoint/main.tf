# ---------------------------------------------------------------------------
# Private Endpoint — connects to the Storage Account blob sub-resource.
# The private_dns_zone_group block attaches the Private DNS Zone so that
# Azure automatically creates and manages the A record:
#   stdeenape001.privatelink.blob.core.windows.net → private IP
# ---------------------------------------------------------------------------
resource "azurerm_private_endpoint" "this" {
  name                = var.private_endpoint_name
  location            = var.location
  resource_group_name = var.resource_group_name
  subnet_id           = var.pe_subnet_id
  tags                = var.tags

  private_service_connection {
    name                           = "${var.private_endpoint_name}-psc"
    private_connection_resource_id = var.storage_account_id
    subresource_names              = ["blob"]
    is_manual_connection           = false
  }

  # DNS Zone Group — inline block (not a separate resource in AzureRM 3.x).
  # Attaches the Private DNS Zone so Azure manages the A record automatically.
  private_dns_zone_group {
    name                 = var.dns_zone_group_name
    private_dns_zone_ids = [var.private_dns_zone_id]
  }
}
