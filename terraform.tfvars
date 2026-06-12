resource_group_name = "infra-rg"
location            = "canadacentral"
vnet_name           = "terraformvnet"
vnet_address_space  = ["10.0.0.0/16"]
subnet_name        = "admin-subnet"
subnet_address_prefixes = ["10.0.0.0/20"]
network_security_group_name = "myNSG"
nat_gateway_name = "natGateway"