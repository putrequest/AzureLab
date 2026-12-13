output "subnets" {
  description = "Map of created subnets with address prefixes"
  value = {
    for k, s in azurerm_subnet.subnets : k => {
      id               = s.id
      name             = s.name
      address_prefixes = s.address_prefixes
    }
  }
}

output "NSGs" {
  description = "Map of created network security groups"
  value = {
    for k, n in azurerm_network_security_group.NSGs : k => {
      id   = n.id
      name = n.name
    }
  }
}

output "NSG-assocs" {
  description = "Map of created network security group associations with subnets"
  value = {
    for k, a in azurerm_subnet_network_security_group_association.NSG-assocs : k => {
      id        = a.id
      subnet_id = a.subnet_id
      nsg_id    = a.network_security_group_id
    }
  }
}