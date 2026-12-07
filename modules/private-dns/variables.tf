variable "dns_zone_name" {
  description = "Name of the Private DNS Zone. Must be 'privatelink.blob.core.windows.net' for Blob storage private endpoints."
  type        = string
  default     = "privatelink.blob.core.windows.net"

  validation {
    condition     = var.dns_zone_name == "privatelink.blob.core.windows.net"
    error_message = "dns_zone_name must be 'privatelink.blob.core.windows.net' for Blob storage private endpoints."
  }
}

variable "resource_group_name" {
  description = "Name of the Resource Group containing the Private DNS resources."
  type        = string
}

variable "vnet_id" {
  description = "Resource ID of the Virtual Network to link to the Private DNS Zone."
  type        = string
}

variable "vnet_name" {
  description = "Name of the Virtual Network (used to build the VNet link resource name)."
  type        = string
}

variable "tags" {
  description = "A map of tags to apply to Private DNS resources."
  type        = map(string)
  default     = {}
}
