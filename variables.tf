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
  default     = [
    {
      name = "vnet1"
      address_space = ["10.0.0.0/16"]
    },
    {
      name = "vnet2"
      address_space = ["10.1.0.0/16"]
    }
  ]
}

variable "subnet_name" {
  description = "The name of the subnet to create."
  default     = [
    {
      name = "subnet1"
      address_space = ["10.0.0.0/24"]
    },
    {
      name = "subnet2"
      address_space = ["10.1.0.0/24"]
    }
  ]
}
