resource "azurerm_virtual_network" "main" {
  name                = "${local.vnet_prefix}-main"
  resource_group_name = azurerm_resource_group.main.name
  location            = var.region
  address_space       = var.vnet_address_space
}

resource "azurerm_subnet" "subnets" {
  for_each = var.subnet_address_space

  name                 = "${each.key}-subnet"
  resource_group_name  = azurerm_resource_group.main.name
  virtual_network_name = azurerm_virtual_network.main.name
  address_prefixes     = each.value.address_prefixes
}

resource "azurerm_network_security_group" "NSGs" {
  for_each = var.subnet_address_space

  name                = "${each.key}-nsg"
  location            = var.region
  resource_group_name = azurerm_resource_group.main.name
}

resource "azurerm_subnet_network_security_group_association" "NSG-assocs" {
  for_each = var.subnet_address_space

  subnet_id                 = azurerm_subnet.subnets[each.key].id
  network_security_group_id = azurerm_network_security_group.NSGs[each.key].id
}
