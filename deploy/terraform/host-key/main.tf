terraform {
  required_providers {
    tls = {
      source  = "hashicorp/tls"
      version = "~> 4.0"
    }
  }
}

resource "tls_private_key" "host" {
  algorithm = "ED25519"
}

output "cloud_config" {
  description = "Merge into the VM's cloud-config."
  sensitive   = true
  value = {
    ssh_deletekeys = true
    ssh_keys = {
      ed25519_private = tls_private_key.host.private_key_openssh
      ed25519_public  = trimspace(tls_private_key.host.public_key_openssh)
    }
  }
}

output "public_key" {
  description = "Prefix with the VM's address to form a known_hosts line."
  value       = trimspace(tls_private_key.host.public_key_openssh)
}
