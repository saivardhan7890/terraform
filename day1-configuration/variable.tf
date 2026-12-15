
variable "cidr" {
description = "The CIDR block for the VPC"
default = "10.0.0.0/24"
type = string
  
}

variable "name"{
description = "The name of the VPC"
default = "my_vpc"
type = string

}