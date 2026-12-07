variable "name" {
  description = "Name of the Resource Group."
  type        = string

  validation {
    condition     = length(var.name) >= 1 && length(var.name) <= 90
    error_message = "Resource group name must be between 1 and 90 characters."
  }
}

variable "location" {
  description = "Azure region where the Resource Group will be created."
  type        = string
}

variable "tags" {
  description = "A map of tags to apply to the Resource Group."
  type        = map(string)
  default     = {}
}
