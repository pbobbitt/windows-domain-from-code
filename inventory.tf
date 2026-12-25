# Writes the Ansible inventory from the VM IPs that the guest agent reports

locals {
  lab_vms = merge(
    { (var.dc_name) = proxmox_virtual_environment_vm.dc },
    proxmox_virtual_environment_vm.client,
  )

  lab_ips = {
    for name, vm in local.lab_vms : name => try([for a in flatten(vm.ipv4_addresses) : a if !startswith(a, "127.") && !startswith(a, "169.254.")][0], "")
  }
}

resource "local_file" "ansible_inventory" {
  filename = "${path.root}/ansible/inventory/hosts.yml"
  content = yamlencode({
    all = {
      children = {
        windows = {
          children = {
            dc = {
              hosts = { (var.dc_name) = { ansible_host = local.lab_ips[var.dc_name] } }
            }
            clients = {
              hosts = { for name in keys(var.clients) : name => { ansible_host = local.lab_ips[name] } }
            }
          }
        }
      }
    }
  })
}
