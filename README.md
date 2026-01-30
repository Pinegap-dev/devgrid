# TruckCo Logistics – Azure Web Server Automation

Automated deployment of a hardened Linux VM on Azure to host the TruckCo trucking tracker web stub. Infrastructure is provisioned with Terraform; configuration is applied with Ansible (Nginx + hardening + UFW). Terraform auto-generates the Ansible inventory.

## Prerequisites
- Azure subscription with permissions to create RG/VM/Network and (optionally) read an existing Key Vault.
- Azure CLI (`az`) if running locally; in GitHub Actions we rely on ARM_* secrets.
- Terraform >= 1.6, Ansible >= 2.14.
- SSH keypair; public key provided to Terraform, private key available (pipeline injects it).
- Auth via Service Principal (local or Actions) using envs:
  - `ARM_SUBSCRIPTION_ID`, `ARM_TENANT_ID`, `ARM_CLIENT_ID`, `ARM_CLIENT_SECRET`

## Quick start (GitHub Actions)
1) Configure in the repo (Settings > Secrets and variables > Actions):
   - **Secrets:** `ARM_SUBSCRIPTION_ID`, `ARM_TENANT_ID`, `ARM_CLIENT_ID`, `ARM_CLIENT_SECRET`, `SSH_PRIVATE_KEY`, `SSH_PUBLIC_KEY` (if not using Key Vault)
   - **Variables:** `ALLOWED_SSH_CIDR`, `ADMIN_USERNAME`, `AZURE_LOCATION` (e.g., eastus), `PROJECT_NAME` (e.g., truckco), `VM_SIZE` (e.g., Standard_B1s)
   - Optional Key Vault: `KEY_VAULT_NAME`, `KEY_VAULT_RG`, `KV_SSH_CIDR_SECRET`, `KV_SSH_PUBKEY_SECRET`
2) Pipeline: `.github/workflows/deploy.yml` chains Terraform -> Ansible:
   - Terraform: provisions RG, VNet/Subnet, NSG, IP, NIC, VM and generates `ansible/hosts.ini`.
   - Ansible: applies hardening + Nginx + UFW using the generated inventory.
3) Trigger: push to `main` or `Run workflow` (workflow_dispatch).

## Quick start (local)
1) `cd terraform && cp terraform.tfvars.example terraform.tfvars` and edit values (or export TF_VAR_*).
2) `terraform init && terraform apply -auto-approve`
3) `cd ../ansible && ansible-playbook -i hosts.ini playbook.yml`

## What Terraform creates
- Resource Group, VNet + Subnet (10.10.1.0/24), static Public IP.
- NSG: allow SSH from `allowed_ssh_cidr` (or Key Vault secret), allow HTTP 80 from anywhere, deny other inbound.
- NIC + Linux VM (Ubuntu 22.04), password auth disabled, SSH key only.
- Generated `ansible/hosts.ini` with VM public IP, admin user, and SSH key path.

## What Ansible configures
- Apt update/dist-upgrade.
- SSH hardening: disable root login and password auth.
- Nginx installed/enabled; custom `index.html` stub message.
- `ufw` installed/enabled: allow 22 and 80, deny other inbound.

## Design decisions
- Minimal single-subnet VNet per requirements; static Standard Public IP to avoid drift.
- NSG restricts SSH to operator IP via variable; HTTP open as required.
- SSH hardening + UFW mirror NSG for defense in depth.
- Inventory generation via Terraform to remove manual IP plumbing between TF/Ansible; optional Key Vault to centralize SSH CIDR/public key.
- Ubuntu LTS base image for stability and package availability.

## Cleanup
```bash
cd terraform
terraform destroy
```
