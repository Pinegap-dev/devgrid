locals {
  resource_group_name = "${var.project_name}-rg"
  vnet_name           = "${var.project_name}-vnet"
  subnet_name         = "${var.project_name}-subnet"
  nsg_name            = "${var.project_name}-nsg"
  public_ip_name      = "${var.project_name}-pip"
  nic_name            = "${var.project_name}-nic"
  vm_name             = "${var.project_name}-vm"

  use_kv = var.key_vault_name != "" && var.key_vault_resource_group != ""

  allowed_ssh_cidr_resolved = local.use_kv ? data.azurerm_key_vault_secret.allowed_ssh[0].value : var.allowed_ssh_cidr
  ssh_public_key_resolved   = local.use_kv ? data.azurerm_key_vault_secret.ssh_pubkey[0].value   : var.ssh_public_key
}

data "azurerm_key_vault" "kv" {
  count               = local.use_kv ? 1 : 0
  name                = var.key_vault_name
  resource_group_name = var.key_vault_resource_group
}

data "azurerm_key_vault_secret" "allowed_ssh" {
  count        = local.use_kv ? 1 : 0
  name         = var.kv_allowed_ssh_secret_name
  key_vault_id = data.azurerm_key_vault.kv[0].id
}

data "azurerm_key_vault_secret" "ssh_pubkey" {
  count        = local.use_kv ? 1 : 0
  name         = var.kv_ssh_public_key_secret_name
  key_vault_id = data.azurerm_key_vault.kv[0].id
}

module "resource_group" {
  source   = "./modules/resource_group"
  name     = local.resource_group_name
  location = var.location
  tags     = var.tags
}

module "network" {
  source              = "./modules/network"
  resource_group_name = module.resource_group.name
  location            = module.resource_group.location
  vnet_name           = local.vnet_name
  subnet_name         = local.subnet_name
  address_space       = ["10.10.0.0/16"]
  subnet_prefixes     = ["10.10.1.0/24"]
  tags                = var.tags
}

module "nsg" {
  source              = "./modules/nsg"
  resource_group_name = module.resource_group.name
  location            = module.resource_group.location
  nsg_name            = local.nsg_name
  allowed_ssh_cidr    = local.allowed_ssh_cidr_resolved
  tags                = var.tags
}

module "public_ip" {
  source              = "./modules/public_ip"
  resource_group_name = module.resource_group.name
  location            = module.resource_group.location
  name                = local.public_ip_name
  tags                = var.tags
}

module "network_interface" {
  source              = "./modules/network_interface"
  resource_group_name = module.resource_group.name
  location            = module.resource_group.location
  name                = local.nic_name
  subnet_id           = module.network.subnet_id
  public_ip_id        = module.public_ip.id
  tags                = var.tags
}

resource "azurerm_network_interface_security_group_association" "nsg_assoc" {
  network_interface_id      = module.network_interface.id
  network_security_group_id = module.nsg.id
}

module "vm" {
  source              = "./modules/vm"
  resource_group_name = module.resource_group.name
  location            = module.resource_group.location
  name                = local.vm_name
  vm_size             = var.vm_size
  admin_username      = var.admin_username
  ssh_public_key      = local.ssh_public_key_resolved
  network_interface_id = module.network_interface.id
  tags                = var.tags
}

resource "local_file" "ansible_inventory" {
  filename = "${path.module}/../ansible/hosts.ini"
  content = templatefile("${path.module}/templates/hosts.tpl", {
    public_ip        = module.public_ip.ip_address
    admin_user       = var.admin_username
    private_key_path = var.ssh_private_key_path
  })
}
