variable "name" {
  description = "Key Vault name — must be globally unique, 3-24 chars, alphanumeric + dashes"
  type        = string
}

variable "resource_group_name" {
  type = string
}

variable "location" {
  type = string
}

variable "tenant_id" {
  description = "Azure AD tenant ID — normally sourced from azurerm_client_config in the caller"
  type        = string
}

variable "sku_name" {
  description = "standard or premium"
  type        = string
  default     = "standard"
}

variable "purge_protection_enabled" {
  description = "Prevents permanent deletion during retention period. Should be true for anything beyond dev."
  type        = bool
  default     = false
}

variable "soft_delete_retention_days" {
  type    = number
  default = 90
}

variable "tags" {
  type    = map(string)
  default = {}
}

variable "administrator_object_ids" {
  description = "Object IDs (users, groups, or the CI/CD service principal) that get Key Vault Administrator rights so they can create/manage secrets."
  type        = list(string)
  default     = []
}

resource "azurerm_key_vault" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location
  tenant_id           = var.tenant_id
  sku_name            = var.sku_name

  # RBAC over legacy access policies — access is granted via standard Azure
  # role assignments (Key Vault Secrets Officer, Key Vault Secrets User, etc.)
  # instead of a vault-specific access policy list. Easier to audit, and it's
  # the direction Microsoft is pushing.
  enable_rbac_authorization = true

  purge_protection_enabled   = var.purge_protection_enabled
  soft_delete_retention_days = var.soft_delete_retention_days

  # Deny public network access by default — everything should reach this
  # vault via private endpoint once the networking module exists (Step 4).
  # Left "Allow" for now so Step 2 is usable standalone; we'll lock this
  # down when networking lands.
  public_network_access_enabled = true

  network_acls {
    default_action = "Allow"
    bypass         = "AzureServices"
  }

  tags = var.tags
}

resource "azurerm_role_assignment" "administrators" {
  for_each = toset(var.administrator_object_ids)

  scope                = azurerm_key_vault.this.id
  role_definition_name = "Key Vault Administrator"
  principal_id         = each.value
}

output "id" {
  value = azurerm_key_vault.this.id
}

output "name" {
  value = azurerm_key_vault.this.name
}

output "vault_uri" {
  value = azurerm_key_vault.this.vault_uri
}
