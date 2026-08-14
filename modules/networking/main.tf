variable "resource_group_name" {
  type = string
}

variable "location" {
  type = string
}

variable "vnet_address_space" {
  type    = list(string)
  default = ["10.10.0.0/16"]
}

variable "tags" {
  type    = map(string)
  default = {}
}

resource "azurerm_virtual_network" "this" {
  name                = "vnet-avia-dev"
  resource_group_name = var.resource_group_name
  location            = var.location
  address_space       = var.vnet_address_space
  tags                = var.tags
}

# Subnet for the App Service to VNet-integrate into (outbound traffic only —
# this is what lets the App Service reach the SQL DB and Key Vault privately).
# Needs "delegation" to Microsoft.Web/serverFarms — App Service subnets are
# a special case in Azure networking, worth knowing for the interview.
resource "azurerm_subnet" "app" {
  name                 = "snet-app"
  resource_group_name = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.this.name
  address_prefixes     = ["10.10.1.0/24"]

  delegation {
    name = "app-service-delegation"
    service_delegation {
      name    = "Microsoft.Web/serverFarms"
      actions = ["Microsoft.Network/virtualNetworks/subnets/action"]
    }
  }
}

# Subnet for private endpoints (SQL DB, Key Vault land here). Private
# endpoints give each PaaS service a private IP inside your VNet instead of
# only being reachable over the public internet.
resource "azurerm_subnet" "data" {
  name                 = "snet-data"
  resource_group_name = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.this.name
  address_prefixes     = ["10.10.2.0/24"]

  private_endpoint_network_policies = "Disabled" # required for private endpoints to attach
}

output "vnet_id" {
  value = azurerm_virtual_network.this.id
}

output "app_subnet_id" {
  value = azurerm_subnet.app.id
}

output "data_subnet_id" {
  value = azurerm_subnet.data.id
}
