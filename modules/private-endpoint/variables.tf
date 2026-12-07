variable "private_endpoint_name" {
  description = "Name of the Private Endpoint resource."
  type        = string
}

variable "location" {
  description = "Azure region for the Private Endpoint."
  type        = string
}

variable "resource_group_name" {
  description = "Name of the Resource Group containing the Private Endpoint."
  type        = string
}

variable "pe_subnet_id" {
  description = "Resource ID of the subnet where the Private Endpoint NIC will be placed. Must have private_endpoint_network_policies = Disabled."
  type        = string
}

variable "storage_account_id" {
  description = "Resource ID of the Storage Account to connect via Private Endpoint."
  type        = string
}

variable "private_dns_zone_id" {
  description = "Resource ID of the Private DNS Zone to attach via the DNS Zone Group."
  type        = string
}

variable "dns_zone_group_name" {
  description = "Name of the Private DNS Zone Group (e.g. zg-deena-blob-dev)."
  type        = string
}

variable "tags" {
  description = "A map of tags to apply to the Private Endpoint."
  type        = map(string)
  default     = {}
}
