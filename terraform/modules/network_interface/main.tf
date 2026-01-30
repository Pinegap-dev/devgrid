variable "resource_group_name" { type = string }
variable "location" { type = string }
variable "name" { type = string }
variable "subnet_id" { type = string }
variable "public_ip_id" { type = string }
variable "tags" { type = map(string) }

resource "azurerm_network_interface" "nic" {
  name                = var.name
  location            = var.location
  resource_group_name = var.resource_group_name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = var.subnet_id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = var.public_ip_id
  }

  tags = var.tags
}

output "id" {
  value = azurerm_network_interface.nic.id
}
