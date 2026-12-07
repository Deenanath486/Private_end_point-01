variable "vm_name" {
  description = "Name of the Windows Virtual Machine."
  type        = string

  validation {
    condition     = length(var.vm_name) >= 1 && length(var.vm_name) <= 15
    error_message = "Windows VM name must be between 1 and 15 characters."
  }
}

variable "nic_name" {
  description = "Name of the Network Interface Card."
  type        = string
}

variable "pip_name" {
  description = "Name of the Public IP address resource."
  type        = string
}

variable "location" {
  description = "Azure region for the Virtual Machine and its associated resources."
  type        = string
}

variable "resource_group_name" {
  description = "Name of the Resource Group containing the VM."
  type        = string
}

variable "vm_subnet_id" {
  description = "Resource ID of the subnet the VM NIC will be placed in."
  type        = string
}

variable "vm_size" {
  description = "Azure VM SKU size (e.g. Standard_B2s)."
  type        = string
  default     = "Standard_B2s"
}

variable "admin_username" {
  description = "Administrator username for the Windows VM. Must not be 'admin' or 'administrator'."
  type        = string
  sensitive   = true

  validation {
    condition     = !contains(["admin", "administrator", "root", "guest"], lower(var.admin_username))
    error_message = "admin_username must not be a reserved name (admin, administrator, root, guest)."
  }
}

variable "admin_password" {
  description = "Administrator password for the Windows VM. Must meet Azure complexity requirements (12+ chars, upper, lower, digit, special)."
  type        = string
  sensitive   = true

  validation {
    condition     = length(var.admin_password) >= 12
    error_message = "admin_password must be at least 12 characters long."
  }
}

variable "tags" {
  description = "A map of tags to apply to all VM resources."
  type        = map(string)
  default     = {}
}
