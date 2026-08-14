# =============================================================================
# STEP 1: Resource Group only.
# We'll add networking, key-vault, service-bus, sql, cosmos-db, storage,
# monitoring, and app-service modules here one at a time in the next steps.
# =============================================================================

module "resource_group" {
  source = "../../modules/resource-group"

  name     = "rg-${var.project_prefix}-${var.environment}"
  location = var.location
  tags     = var.common_tags
}
