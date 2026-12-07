# ---------------------------------------------------------------------------
# Global
# ---------------------------------------------------------------------------
variable "location" {
  description = "Azure region for all resources."
  type        = string
  default     = "centralindia"
}

variable "tags" {
  description = "Common tags applied to every resource in the lab."
  type        = map(string)
  default = {
    Environment = "Development"
    Project     = "Azure-Private-Endpoint-Lab"
    ManagedBy   = "Terraform"
    Owner       = "Deenanath"
  }
}

# ---------------------------------------------------------------------------
# Resource Group
# ---------------------------------------------------------------------------
variable "resource_group_name" {
  description = "Name of the Resource Group."
  type        = string
  default     = "rg-deena-pe-lab"
}

# ---------------------------------------------------------------------------
# Networking
# ---------------------------------------------------------------------------
variable "vnet_name" {
  description = "Name of the Virtual Network."
  type        = string
  default     = "vnet-deena-pe-dev"
}

variable "vnet_address_space" {
  description = "CIDR address space for the Virtual Network."
  type        = string
  default     = "10.10.0.0/16"
}

variable "vm_subnet_name" {
  description = "Name of the VM subnet."
  type        = string
  default     = "snet-deena-vm-dev"
}

variable "vm_subnet_prefix" {
  description = "CIDR prefix for the VM subnet."
  type        = string
  default     = "10.10.1.0/24"
}

variable "pe_subnet_name" {
  description = "Name of the Private Endpoint subnet."
  type        = string
  default     = "snet-deena-pe-dev"
}

variable "pe_subnet_prefix" {
  description = "CIDR prefix for the Private Endpoint subnet."
  type        = string
  default     = "10.10.2.0/24"
}

# ---------------------------------------------------------------------------
# Network Security Group
# ---------------------------------------------------------------------------
variable "nsg_name" {
  description = "Name of the Network Security Group."
  type        = string
  default     = "nsg-deena-vm-dev"
}

variable "admin_rdp_source_ips" {
  description = "List of public IPs in CIDR notation allowed to RDP into the VM. Add each user's IP as a /32."
  type        = list(string)
}

# ---------------------------------------------------------------------------
# Virtual Machine
# ---------------------------------------------------------------------------
variable "vm_name" {
  description = "Name of the Windows Virtual Machine (max 15 chars)."
  type        = string
  default     = "vm-deena-client"
}

variable "nic_name" {
  description = "Name of the VM Network Interface Card."
  type        = string
  default     = "nic-deena-client-dev"
}

variable "pip_name" {
  description = "Name of the VM Public IP address."
  type        = string
  default     = "pip-deena-client-dev"
}

variable "vm_size" {
  description = "Azure VM SKU size."
  type        = string
  default     = "Standard_B2s"
}

variable "vm_admin_username" {
  description = "Administrator username for the Windows VM. Pass via TF_VAR_vm_admin_username environment variable."
  type        = string
  sensitive   = true
}

variable "vm_admin_password" {
  description = "Administrator password for the Windows VM. Pass via TF_VAR_vm_admin_password environment variable."
  type        = string
  sensitive   = true
}

# ---------------------------------------------------------------------------
# Storage Account
# ---------------------------------------------------------------------------
variable "storage_account_name" {
  description = "Globally unique Storage Account name (3-24 chars, lowercase alphanumeric). Change in terraform.tfvars if already taken."
  type        = string
  default     = "stdeenape001"
}

variable "container_name" {
  description = "Name of the Blob container."
  type        = string
  default     = "container1"
}

variable "storage_public_network_access_enabled" {
  description = "Set to true during initial lab setup. Set to false after Private Endpoint is verified."
  type        = bool
  default     = true
}

# ---------------------------------------------------------------------------
# Private Endpoint
# ---------------------------------------------------------------------------
variable "private_endpoint_name" {
  description = "Name of the Private Endpoint."
  type        = string
  default     = "pe-deena-blob-dev"
}

# ---------------------------------------------------------------------------
# Private DNS
# ---------------------------------------------------------------------------
variable "dns_zone_name" {
  description = "Private DNS Zone name for Blob storage private link."
  type        = string
  default     = "privatelink.blob.core.windows.net"
}

variable "dns_zone_group_name" {
  description = "Name of the Private DNS Zone Group."
  type        = string
  default     = "zg-deena-blob-dev"
}
