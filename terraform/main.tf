# Azure Resource Group
# Note: You can either create a new resource group here or reference an existing one
# For testing, we'll create a new resource group

resource "azurerm_resource_group" "main" {
  name     = var.resource_group_name
  location = var.location
  tags     = merge(var.tags, { CreatedDate = timestamp() })
}

# Azure Cognitive Services Account
# This resource will be created with kind="OpenAI" initially
# and can be upgraded to kind="AIServices" by changing the variable

resource "azurerm_cognitive_account" "main" {
  name                = var.cognitive_account_name
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  kind                = var.kind
  sku_name            = var.sku_name

  public_network_access_enabled = var.public_network_access_enabled

  tags = merge(var.tags, { CreatedDate = timestamp() })
}

