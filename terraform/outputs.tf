output "public_ip" {
  description = "Public IP of the web server."
  value       = module.public_ip.ip_address
}

output "ansible_inventory" {
  description = "Path to the generated Ansible inventory."
  value       = local_file.ansible_inventory.filename
}
