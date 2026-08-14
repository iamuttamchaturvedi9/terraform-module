# Remote state backend — points at the storage account created in bootstrap/.
# Values here must match the bootstrap outputs exactly.
#
# NOTE: backend blocks can't use variables, so these values are hardcoded.
# If the storage account name changes, update it here manually.

terraform {
  backend "azurerm" {
    resource_group_name  = "rg-avia-tfstate"
    storage_account_name = "aviatfstate001"
    container_name        = "tfstate-dev"
    key                    = "dev.terraform.tfstate"
  }
}
