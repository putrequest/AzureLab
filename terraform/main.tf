locals {
  prefix        = var.project_prefix
  rg_prefix     = "${local.prefix}-rg"
  vnet_prefix   = "${local.prefix}-vnet"
  subnet_prefix = "${local.prefix}-subnet"
}

resource "azurerm_resource_group" "main" {
  name     = local.rg_prefix
  location = var.region
  tags = {
    Name        = "AzureLab main resource group"
    Environment = "Development"
  }
}
