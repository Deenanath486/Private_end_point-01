variable "vnet_name" {
  description = "Name of the Virtual Network."
  type        = string
}

variable "location" {
  description = "Azure region for the Virtual Network."
  type        = string
}

variable "resource_group_name" {
  description = "Name of the Resource Group that contains the Virtual Network."
  type        = string
}

variable "vnet_address_space" {
  description = "CIDR address space for the Virtual Network (e.g. 10.10.0.0/16)."
  type        = string

  validation {
    condition     = can(cidrnetmask(var.vnet_address_space))
    error_message = "vnet_address_space must be a valid CIDR block (e.g. 10.10.0.0/16)."
  }
}

variable "vm_subnet_name" {
  description = "Name of the subnet used by the Windows VM."
  type        = string
}

variable "vm_subnet_prefix" {
  description = "CIDR prefix for the VM subnet (e.g. 10.10.1.0/24)."
  type        = string

  validation {
    condition     = can(cidrnetmask(var.vm_subnet_prefix))
    error_message = "vm_subnet_prefix must be a valid CIDR block."
  }
}

variable "pe_subnet_name" {
  description = "Name of the subnet used by the Private Endpoint."
  type        = string
}

variable "pe_subnet_prefix" {
  description = "CIDR prefix for the Private Endpoint subnet (e.g. 10.10.2.0/24)."
  type        = string

  validation {
    condition     = can(cidrnetmask(var.pe_subnet_prefix))
    error_message = "pe_subnet_prefix must be a valid CIDR block."
  }
}

variable "tags" {
  description = "A map of tags to apply to all networking resources."
  type        = map(string)
  default     = {}
}
