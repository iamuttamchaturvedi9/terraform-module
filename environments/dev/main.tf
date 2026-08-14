# =============================================================================
# STEP 1: Resource Group
# STEP 2: Key Vault (this step)
# Remaining: networking, service-bus, sql, cosmos-db, storage, monitoring,
# app-service — added one at a time in the next steps.
# =============================================================================

# Gives us the current tenant ID and the object ID of whoever/whatever is
# running `terraform apply` (your user account locally, or the CI/CD service
# principal in a pipeline) — used to grant Key Vault admin rights below.
data "azurerm_client_config" "current" {}

module "resource_group" {
  source = "../../modules/resource-group"

  name     = "rg-${var.project_prefix}-${var.environment}"
  location = var.location
  tags     = var.common_tags
}

module "key_vault" {
  source = "../../modules/key-vault"

  name                 = "kv-${var.project_prefix}-${var.environment}"
  resource_group_name = module.resource_group.name
  location             = module.resource_group.location
  tenant_id             = data.azurerm_client_config.current.tenant_id

  # dev: purge protection off so you can freely destroy/recreate while testing.
  # Flip to true for staging/prod (this becomes a per-environment tfvars value).
  purge_protection_enabled = false

  administrator_object_ids = [
    data.azurerm_client_config.current.object_id
  ]

  tags = var.common_tags
}

module "networking" {
  source = "../../modules/networking"

  resource_group_name = module.resource_group.name
  location             = module.resource_group.location
  tags                 = var.common_tags
}

module "sql" {
  source = "../../modules/sql"

  resource_group_name = module.resource_group.name
  location             = module.resource_group.location
  sql_server_name       = "sql-${var.project_prefix}-${var.environment}-001" # must be globally unique
  database_name         = "appdb"
  key_vault_id           = module.key_vault.id
  data_subnet_id         = module.networking.data_subnet_id
  vnet_id                = module.networking.vnet_id

  tags = var.common_tags
}
