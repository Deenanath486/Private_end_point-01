resource "azurerm_network_security_group" "this" {
  name                = var.nsg_name
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = var.tags
}

# Allow RDP from one or more specified source IPs — never open to the internet.
# To allow multiple IPs, set admin_rdp_source_ips as a list in terraform.tfvars:
#   admin_rdp_source_ips = ["203.0.113.10/32", "203.0.113.20/32"]
resource "azurerm_network_security_rule" "allow_rdp_inbound" {
  name                         = "Allow-RDP-Inbound"
  priority                     = 100
  direction                    = "Inbound"
  access                       = "Allow"
  protocol                     = "Tcp"
  source_port_range            = "*"
  destination_port_range       = "3389"
  source_address_prefixes      = var.admin_rdp_source_ips   # list — supports multiple IPs
  destination_address_prefix   = "*"
  resource_group_name          = var.resource_group_name
  network_security_group_name  = azurerm_network_security_group.this.name
  description                  = "Allow RDP from specified administrator IPs only."
}

# Deny all other inbound traffic explicitly
resource "azurerm_network_security_rule" "deny_all_inbound" {
  name                        = "Deny-All-Inbound"
  priority                    = 4096
  direction                   = "Inbound"
  access                      = "Deny"
  protocol                    = "*"
  source_port_range           = "*"
  destination_port_range      = "*"
  source_address_prefix       = "*"
  destination_address_prefix  = "*"
  resource_group_name         = var.resource_group_name
  network_security_group_name = azurerm_network_security_group.this.name
  description                 = "Deny all inbound traffic not explicitly allowed."
}

# Associate NSG with the VM subnet
resource "azurerm_subnet_network_security_group_association" "vm_subnet" {
  subnet_id                 = var.vm_subnet_id
  network_security_group_id = azurerm_network_security_group.this.id
}
