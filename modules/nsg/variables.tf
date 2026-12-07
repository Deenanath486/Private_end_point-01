variable "nsg_name" {
  description = "Name of the Network Security Group."
  type        = string
}

variable "location" {
  description = "Azure region for the NSG."
  type        = string
}

variable "resource_group_name" {
  description = "Name of the Resource Group containing the NSG."
  type        = string
}

variable "vm_subnet_id" {
  description = "Resource ID of the VM subnet to associate the NSG with."
  type        = string
}

variable "admin_rdp_source_ips" {
  description = "List of source IPs/CIDRs allowed to RDP into the VM. Add multiple IPs to allow more users."
  type        = list(string)

  validation {
    condition     = alltrue([for ip in var.admin_rdp_source_ips : can(cidrnetmask(ip))])
    error_message = "All entries in admin_rdp_source_ips must be valid CIDR notation (e.g. 203.0.113.10/32)."
  }
}

variable "tags" {
  description = "A map of tags to apply to the NSG."
  type        = map(string)
  default     = {}
}
