# Ansible Usage & Parametrization

This project uses Ansible to post-configure the Azure VM provisioned by Terraform. The inventory is generated automatically by Terraform at `ansible/hosts.ini`.

## How inventory is built
- Terraform writes `ansible/hosts.ini` with:
  - `public_ip` of the VM
  - `ansible_user` = value of TF var `admin_username` (GitHub Actions variable `ADMIN_USERNAME`)
  - `ansible_ssh_private_key_file` = path from TF var `ssh_private_key_path` (in CI, `/tmp/id_rsa`)
- In the pipeline, `SSH_PRIVATE_KEY` secret is written to `/tmp/id_rsa` and permissions set to 600.

## How to run
- From the repo root (CI does this): `ansible-playbook -i ansible/hosts.ini ansible/playbook.yml`
- Disable host key checking (already set in CI): `ANSIBLE_HOST_KEY_CHECKING=False`

## Overriding variables
- The playbook defines `index_content`, `sshd_config`, etc. To override:
  ```bash
  ansible-playbook -i hosts.ini playbook.yml --extra-vars "index_content='Hello TruckCo!'"
  ```
- To override SSH params (if running locally):
  ```ini
  [web]
  <public_ip> ansible_user=azureuser ansible_ssh_private_key_file=~/.ssh/id_rsa
  ```
  or pass via `--extra-vars "ansible_user=... ansible_ssh_private_key_file=..."`

## Inputs from GitHub Actions vault
- Secrets: `SSH_PRIVATE_KEY`, `SSH_PUBLIC_KEY` (public key also used by Terraform), ARM_* credentials.
- Variables: `ADMIN_USERNAME`, `ALLOWED_SSH_CIDR`, `AZURE_LOCATION`, `PROJECT_NAME`, `VM_SIZE`, optional KV settings (`KEY_VAULT_NAME`, `KEY_VAULT_RG`, etc.).
- Optional Azure Key Vault: can supply `allowed-ssh-cidr` and `ssh-public-key` instead of GH vars; Terraform reads them and still writes `hosts.ini`.

## Tasks performed
- apt dist-upgrade
- SSH hardening: no root login, no password auth
- Install & enable Nginx; deploy index page
- Enable UFW: allow 22/80, deny others
