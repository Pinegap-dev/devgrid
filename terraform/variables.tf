variable "project_name" {
  description = "Prefix for resource naming."
  type        = string
  default     = "truckco"
}

variable "location" {
  description = "Azure region (e.g., eastus)."
  type        = string
  default     = "eastus"
}

variable "allowed_ssh_cidr" {
  description = "CIDR (your public IP/32) allowed to SSH into the VM."
  type        = string
}

variable "admin_username" {
  description = "Admin username for the VM."
  type        = string
  default     = "azureuser"
}

variable "ssh_public_key" {
  description = "SSH public key to authorize on the VM."
  type        = string
}

variable "key_vault_name" {
  description = "Optional: existing Azure Key Vault name to fetch secrets (allowed_ssh_cidr, ssh_public_key). Leave empty to use provided variables."
  type        = string
  default     = ""
}

variable "key_vault_resource_group" {
  description = "Resource group of the Key Vault (required if key_vault_name is set)."
  type        = string
  default     = ""
}

variable "kv_allowed_ssh_secret_name" {
  description = "Key Vault secret name that stores allowed SSH CIDR (e.g., 1.2.3.4/32)."
  type        = string
  default     = "allowed-ssh-cidr"
}

variable "kv_ssh_public_key_secret_name" {
  description = "Key Vault secret name that stores the SSH public key."
  type        = string
  default     = "ssh-public-key"
}

variable "ssh_private_key_path" {
  description = "Path to the private key matching ssh_public_key (used by Ansible inventory)."
  type        = string
  default     = "~/.ssh/id_rsa"
}

variable "vm_size" {
  description = "VM size for the web server."
  type        = string
  default     = "Standard_B1s"
}

variable "tags" {
  description = "Common tags applied to all resources."
  type        = map(string)
  default = {
    Owner       = "truckco"
    Environment = "dev"
    Project     = "trucking-tracker"
  }
}
