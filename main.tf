resource "azurerm_resource_group" "rg" {
    name = var.resource_group_name
    location = var.location
  
}


resource "azurerm_virtual_network" "vnet" {
  count               = length(var.vnet_name)
  name                = var.vnet_name[count.index].name
  address_space       = var.vnet_name[count.index].address_space
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
}

resource "azurerm_subnet" "subnet" {
  count                = length(var.subnet_name)
  name                 = var.subnet_name[count.index].name
  resource_group_name  = azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.vnet[count.index].name
  address_prefixes     = var.subnet_name[count.index].address_space
}