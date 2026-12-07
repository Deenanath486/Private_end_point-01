# =============================================================================
# Azure Private Endpoint Lab — Dev Environment Root Module
# =============================================================================
# Resource dependency order:
#   resource-group
#     → networking
#         → nsg
#         → virtual-machine
#         → storage-account
#         → private-dns (zone + vnet-link only; no zone group here)
#             → private-endpoint (zone group is an inline block inside PE)
# =============================================================================

# ---------------------------------------------------------------------------
# 1. Resource Group
# ---------------------------------------------------------------------------
module "resource_group" {
  source = "../../modules/resource-group"

  name     = var.resource_group_name
  location = var.location
  tags     = var.tags
}

# ---------------------------------------------------------------------------
# 2. Networking — VNet + VM subnet + PE subnet
# ---------------------------------------------------------------------------
module "networking" {
  source = "../../modules/networking"

  vnet_name           = var.vnet_name
  location            = module.resource_group.location
  resource_group_name = module.resource_group.name
  vnet_address_space  = var.vnet_address_space
  vm_subnet_name      = var.vm_subnet_name
  vm_subnet_prefix    = var.vm_subnet_prefix
  pe_subnet_name      = var.pe_subnet_name
  pe_subnet_prefix    = var.pe_subnet_prefix
  tags                = var.tags
}

# ---------------------------------------------------------------------------
# 3. Network Security Group — attached to VM subnet
# ---------------------------------------------------------------------------
module "nsg" {
  source = "../../modules/nsg"

  nsg_name            = var.nsg_name
  location            = module.resource_group.location
  resource_group_name = module.resource_group.name
  vm_subnet_id        = module.networking.vm_subnet_id
  admin_rdp_source_ips = var.admin_rdp_source_ips
  tags                = var.tags
}

# ---------------------------------------------------------------------------
# 4. Windows Virtual Machine — Public IP + NIC + VM
# ---------------------------------------------------------------------------
module "virtual_machine" {
  source = "../../modules/virtual-machine"

  vm_name             = var.vm_name
  nic_name            = var.nic_name
  pip_name            = var.pip_name
  location            = module.resource_group.location
  resource_group_name = module.resource_group.name
  vm_subnet_id        = module.networking.vm_subnet_id
  vm_size             = var.vm_size
  admin_username      = var.vm_admin_username
  admin_password      = var.vm_admin_password
  tags                = var.tags

  depends_on = [module.nsg]
}

# ---------------------------------------------------------------------------
# 5. Storage Account + Blob Container
# ---------------------------------------------------------------------------
module "storage_account" {
  source = "../../modules/storage-account"

  storage_account_name          = var.storage_account_name
  resource_group_name           = module.resource_group.name
  location                      = module.resource_group.location
  container_name                = var.container_name
  public_network_access_enabled = var.storage_public_network_access_enabled
  tags                          = var.tags
}

# ---------------------------------------------------------------------------
# 6. Private DNS — zone + VNet link (zone group is in the PE module)
# ---------------------------------------------------------------------------
module "private_dns" {
  source = "../../modules/private-dns"

  dns_zone_name       = var.dns_zone_name
  resource_group_name = module.resource_group.name
  vnet_id             = module.networking.vnet_id
  vnet_name           = module.networking.vnet_name
  tags                = var.tags
}

# ---------------------------------------------------------------------------
# 7. Private Endpoint — PE + inline DNS Zone Group
#    Depends on DNS zone being created first so the zone ID is available.
# ---------------------------------------------------------------------------
module "private_endpoint" {
  source = "../../modules/private-endpoint"

  private_endpoint_name = var.private_endpoint_name
  location              = module.resource_group.location
  resource_group_name   = module.resource_group.name
  pe_subnet_id          = module.networking.pe_subnet_id
  storage_account_id    = module.storage_account.storage_account_id
  private_dns_zone_id   = module.private_dns.private_dns_zone_id
  dns_zone_group_name   = var.dns_zone_group_name
  tags                  = var.tags
}
