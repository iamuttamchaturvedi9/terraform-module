# =============================================================================
# BOOTSTRAP — creates the storage account that holds Terraform remote state.
# This is the one piece of infra that has to be created BEFORE remote state
# exists, so it intentionally uses local state. Run this once per environment
# tier (or once total if you're sharing one state storage account across envs
# with separate containers/blobs — recommended for a small team).
#
# After this runs, every other Terraform root module points its backend.tf
# at the storage account created here.
# =============================================================================

terraform {
  required_version = ">= 1.7.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.100"
    }
  }

  # Deliberately NO backend block here — this uses local state on purpose.
}

provider "azurerm" {
  features {}
}

variable "location" {
  description = "Azure region for the state storage account"
  type        = string
  default     = "germanywestcentral" # Frankfurt region — matches job's Frankfurt base
}

variable "project_prefix" {
  description = "Short prefix used in resource names, e.g. 'avia'"
  type        = string
  default     = "avia"
}

resource "azurerm_resource_group" "state" {
  name     = "rg-${var.project_prefix}-tfstate"
  location = var.location

  tags = {
    purpose = "terraform-remote-state"
  }
}

resource "azurerm_storage_account" "state" {
  name                            = "${var.project_prefix}tfstate001" # must be globally unique, lowercase, no dashes
  resource_group_name             = azurerm_resource_group.state.name
  location                        = azurerm_resource_group.state.location
  account_tier                    = "Standard"
  account_replication_type        = "GRS" # geo-redundant — state is critical, don't lose it
  min_tls_version                 = "TLS1_2"
  allow_nested_items_to_be_public = false

  blob_properties {
    versioning_enabled = true # lets you recover a previous state file if something goes wrong

    delete_retention_policy {
      days = 30
    }
  }

  tags = {
    purpose = "terraform-remote-state"
  }
}

# Separate container per environment keeps blast radius contained and makes
# RBAC-per-environment possible later if you need it.
resource "azurerm_storage_container" "dev" {
  name                  = "tfstate-dev"
  storage_account_name = azurerm_storage_account.state.name
  container_access_type = "private"
}

resource "azurerm_storage_container" "staging" {
  name                  = "tfstate-staging"
  storage_account_name = azurerm_storage_account.state.name
  container_access_type = "private"
}

resource "azurerm_storage_container" "prod" {
  name                  = "tfstate-prod"
  storage_account_name = azurerm_storage_account.state.name
  container_access_type = "private"
}

output "storage_account_name" {
  value = azurerm_storage_account.state.name
}

output "resource_group_name" {
  value = azurerm_resource_group.state.name
}
