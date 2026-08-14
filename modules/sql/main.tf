variable "resource_group_name" {
  type = string
}

variable "location" {
  type = string
}

variable "sql_server_name" {
  description = "Must be globally unique across Azure"
  type        = string
}

variable "database_name" {
  type    = string
  default = "appdb"
}

variable "admin_login" {
  type    = string
  default = "sqladmin"
}

variable "key_vault_id" {
  description = "Key Vault to store the generated admin password in"
  type        = string
}

variable "data_subnet_id" {
  description = "Subnet the private endpoint will attach to"
  type        = string
}

variable "vnet_id" {
  description = "Needed to create the private DNS zone link"
  type        = string
}

variable "sku_name" {
  description = "e.g. Basic, S0, GP_S_Gen5_1 (serverless). Basic is cheapest for dev/interview-practice."
  type        = string
  default     = "Basic"
}

variable "tags" {
  type    = map(string)
  default = {}
}

# Generates a strong random password so nobody has to invent or type one.
resource "random_password" "sql_admin" {
  length      = 24
  special     = true
  min_upper   = 2
  min_lower   = 2
  min_numeric = 2
  min_special = 2
}

resource "azurerm_mssql_server" "this" {
  name                         = var.sql_server_name
  resource_group_name         = var.resource_group_name
  location                     = var.location
  version                       = "12.0"
  administrator_login           = var.admin_login
  administrator_login_password = random_password.sql_admin.result
  minimum_tls_version           = "1.2"

  # No public network access — this DB should only be reachable via the
  # private endpoint below (or from Azure services if you flip the flag).
  public_network_access_enabled = false

  tags = var.tags
}

resource "azurerm_mssql_database" "this" {
  name        = var.database_name
  server_id   = azurerm_mssql_server.this.id
  sku_name    = var.sku_name

  # Point-in-time restore window — the DBA/interview-relevant setting.
  # 7 days is the Basic-tier default; higher tiers allow up to 35.
  short_term_retention_policy {
    retention_days = 7
  }

  tags = var.tags
}

# --- Private networking ------------------------------------------------

resource "azurerm_private_dns_zone" "sql" {
  name                = "privatelink.database.windows.net"
  resource_group_name = var.resource_group_name
}

resource "azurerm_private_dns_zone_virtual_network_link" "sql" {
  name                  = "sql-dns-link"
  resource_group_name   = var.resource_group_name
  private_dns_zone_name = azurerm_private_dns_zone.sql.name
  virtual_network_id   = var.vnet_id
}

resource "azurerm_private_endpoint" "sql" {
  name                = "pe-${var.sql_server_name}"
  resource_group_name = var.resource_group_name
  location             = var.location
  subnet_id             = var.data_subnet_id

  private_service_connection {
    name                           = "sql-connection"
    private_connection_resource_id = azurerm_mssql_server.this.id
    subresource_names               = ["sqlServer"]
    is_manual_connection             = false
  }

  private_dns_zone_group {
    name                 = "sql-dns-zone-group"
    private_dns_zone_ids = [azurerm_private_dns_zone.sql.id]
  }

  tags = var.tags
}

# --- Store admin credentials in Key Vault, not in state output ---------

resource "azurerm_key_vault_secret" "sql_admin_login" {
  name         = "${var.sql_server_name}-admin-login"
  value         = var.admin_login
  key_vault_id = var.key_vault_id
}

resource "azurerm_key_vault_secret" "sql_admin_password" {
  name         = "${var.sql_server_name}-admin-password"
  value         = random_password.sql_admin.result
  key_vault_id = var.key_vault_id
}

output "sql_server_id" {
  value = azurerm_mssql_server.this.id
}

output "sql_server_fqdn" {
  value = azurerm_mssql_server.this.fully_qualified_domain_name
}

output "database_name" {
  value = azurerm_mssql_database.this.name
}
