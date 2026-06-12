variable "resource_group_name" {
  description = "The name of the resource group in which to create the resources."
  type        = string
}

variable "location" {
  description = "The location of the resource group in which to create the resources."
  type        = string
}

variable "vnet_name" {
  description = "The name of the virtual network to create."
  type        = string
  default     = "terraformvnet"
}

variable "vnet_address_space" {
  description = "The address space of the virtual network."
  type        = list(string)
  default     = ["10.0.0.0/16"]
}

variable "subnet_name" {
  description = "The name of the subnet to create."
  type        = string
  default     = "subnet"
}

variable "subnet_address_prefixes" {
  description = "The address prefixes of the subnet."
  type        = list(string)
  default     = ["10.0.0.0/20"]
}

variable "network_security_group_name" {
  description = "The name of the network security group to create."
  type        = string
  default     = "myNSG"
}

variable "nat_gateway_name" {
  description = "The name of the NAT gateway to create."
  type        = string
  default     = "natGateway"
}