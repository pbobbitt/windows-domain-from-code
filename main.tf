terraform {
  required_version = ">= 1.6"

  required_providers {
    proxmox = {
      source  = "bpg/proxmox"
      version = ">= 0.70"
    }
    local = {
      source = "hashicorp/local"
    }
  }
}

# Token is read from the PROXMOX_VE_API_TOKEN environment variable
provider "proxmox" {
  endpoint = var.pve_endpoint
  insecure = true # node uses a self-signed cluster CA
}

# DC

resource "proxmox_virtual_environment_vm" "dc" {
  name      = var.dc_name
  node_name = var.pve_node
  vm_id     = var.dc_vm_id
  pool_id   = var.lab_pool
  started   = true

  bios    = "ovmf"
  machine = "pc-q35-10.1"

  efi_disk {
    datastore_id      = var.lab_datastore
    type              = "4m"
    pre_enrolled_keys = true
  }

  clone {
    vm_id     = var.server_template_id
    full      = true
    node_name = var.pve_node
  }

  cpu {
    cores = 2
    type  = "x86-64-v2-AES"
  }

  memory {
    dedicated = 4096
  }

  agent {
    enabled = true
  }

  operating_system {
    type = "win10"
  }

  network_device {
    bridge = var.lab_bridge
  }
}

# Clients

resource "proxmox_virtual_environment_vm" "client" {
  for_each = var.clients

  name      = each.key
  node_name = var.pve_node
  vm_id     = each.value
  pool_id   = var.lab_pool
  started   = true

  bios    = "ovmf"
  machine = "pc-q35-10.1"

  efi_disk {
    datastore_id = var.lab_datastore
    type         = "4m"
  }

  tpm_state {
    datastore_id = var.lab_datastore
    version      = "v2.0"
  }

  clone {
    vm_id     = var.client_template_id
    full      = true
    node_name = var.pve_node
  }

  cpu {
    cores = 2
    type  = "host"
  }

  memory {
    dedicated = 4096
  }

  agent {
    enabled = true
  }

  operating_system {
    type = "win11"
  }

  network_device {
    bridge = var.lab_bridge
  }
}
