# GitHub Actions Vault Setup (Secrets & Variables)

Use `Settings > Secrets and variables > Actions` in the repository.

## Secrets (required)
- `ARM_SUBSCRIPTION_ID` – Azure subscription ID  
- `ARM_TENANT_ID` – Tenant ID  
- `ARM_CLIENT_ID` – Service Principal client ID  
- `ARM_CLIENT_SECRET` – Service Principal client secret  
- `SSH_PRIVATE_KEY` – Private key matching `SSH_PUBLIC_KEY` (used by Ansible at /tmp/id_rsa)  
- `SSH_PUBLIC_KEY` – Public key authorized on the VM (used by Terraform when Key Vault is not used)

## Variables (required)
- `ALLOWED_SSH_CIDR` – Your IP CIDR for SSH (e.g., `1.2.3.4/32`)  
- `ADMIN_USERNAME` – Admin username on the VM (e.g., `azureuser`)  
- `AZURE_LOCATION` – Region (e.g., `eastus`)  
- `PROJECT_NAME` – Resource prefix (e.g., `truckco`)  
- `VM_SIZE` – VM size (e.g., `Standard_B1s`)

## Variables (optional – Key Vault integration)
- `KEY_VAULT_NAME` – Existing Key Vault name  
- `KEY_VAULT_RG` – Resource Group of the Key Vault  
- `KV_SSH_CIDR_SECRET` – Secret name in KV with SSH CIDR (default: `allowed-ssh-cidr`)  
- `KV_SSH_PUBKEY_SECRET` – Secret name in KV with the SSH public key (default: `ssh-public-key`)

## Where they are used
- Terraform (workflow `deploy.yml`) reads these as TF_VAR_* to create RG, VNet/Subnet, NSG, Public IP, NIC, VM, and to generate `ansible/hosts.ini`.
- Ansible uses the generated inventory and the private key `/tmp/id_rsa` (from `SSH_PRIVATE_KEY`) to apply the playbook.

## How to add them
1. Go to GitHub repo → Settings → Secrets and variables → Actions.  
2. Under **Secrets**, add each item from the Secrets list.  
3. Under **Variables**, add each item from the Variables list (required, plus optional KV items if applicable).  
4. Save. The workflow `.github/workflows/deploy.yml` will consume them automatically at run time.

## Tip
If using Key Vault, you still need ARM_* credentials and `SSH_PRIVATE_KEY` for Ansible. `ALLOWED_SSH_CIDR` and `SSH_PUBLIC_KEY` can be left empty or kept as fallback.
