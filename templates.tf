# Templates are built by hand in the console. Terraform only tracks them so they
# are never destroyed by accident.

resource "proxmox_virtual_environment_vm" "server_template" {
  name      = "win2019-template"
  node_name = var.pve_node
  vm_id     = var.server_template_id
  pool_id   = var.lab_pool
  started   = false
  template  = true
  on_boot   = false

  bios          = "ovmf"
  machine       = "pc-q35-10.1"
  scsi_hardware = "virtio-scsi-single"

  boot_order = ["sata0", "ide2", "net0", "sata1"]

  operating_system {
    type = "win10"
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

  efi_disk {
    datastore_id      = var.lab_datastore
    type              = "4m"
    pre_enrolled_keys = true
  }

  disk {
    datastore_id = var.lab_datastore
    interface    = "sata0"
    size         = 40
    file_format  = "raw"
  }

  network_device {
    bridge   = var.lab_bridge
    model    = "e1000"
    firewall = true
  }

  # Install media is ejected by hand before sysprep, and the GUI owns power state.
  lifecycle {
    ignore_changes  = [started, cdrom]
    prevent_destroy = true
  }
}

resource "proxmox_virtual_environment_vm" "win11_template" {
  name      = "win11-template"
  node_name = var.pve_node
  vm_id     = var.client_template_id
  pool_id   = var.lab_pool
  started   = false
  template  = true

  bios    = "ovmf"
  machine = "pc-q35-10.1"

  boot_order = ["ide2", "sata0", "net0", "sata1"]

  operating_system {
    type = "win11"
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

  efi_disk {
    datastore_id = var.lab_datastore
    type         = "4m"
  }

  tpm_state {
    datastore_id = var.lab_datastore
    version      = "v2.0"
  }

  disk {
    datastore_id = var.lab_datastore
    interface    = "sata0"
    size         = 64
    file_format  = "raw"
  }

  cdrom {
    file_id   = var.win11_iso_file
    interface = "ide2"
  }

  network_device {
    bridge = var.lab_bridge
  }

  # Windows runs from the console after creation, so Terraform must not fight the
  # power state or the install ISO once you start installing by hand.
  lifecycle {
    ignore_changes  = [started, cdrom]
    prevent_destroy = true
  }
}
