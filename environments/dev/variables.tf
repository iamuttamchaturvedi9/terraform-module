variable "project_prefix" {
  description = "Short prefix used in resource names, e.g. 'avia'"
  type        = string
  default     = "avia"
}

variable "environment" {
  description = "Environment name — dev, staging, prod"
  type        = string
  default     = "dev"
}

variable "location" {
  description = "Azure region"
  type        = string
  default     = "germanywestcentral"
}

variable "common_tags" {
  description = "Tags applied to every resource in this environment"
  type        = map(string)
  default = {
    environment = "dev"
    managed_by  = "terraform"
    project     = "aviation-platform"
  }
}
