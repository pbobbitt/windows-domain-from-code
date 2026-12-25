variable "pve_endpoint" {
  description = "Proxmox API endpoint"
  type        = string
  default     = "https://10.50.0.5:8006/"
}

variable "pve_node" {
  description = "Proxmox node that hosts the lab"
  type        = string
  default     = "pve"
}

variable "lab_bridge" {
  description = "Bridge the lab NICs attach to"
  type        = string
  default     = "vmbr0"
}

variable "lab_datastore" {
  description = "Datastore for lab VM disks and EFI/TPM state"
  type        = string
  default     = "local-lvm"
}

variable "lab_pool" {
  description = "Proxmox resource pool the lab VMs and templates belong to"
  type        = string
  default     = "Lab"
}

variable "server_template_id" {
  description = "VM ID of the Windows Server template"
  type        = number
  default     = 3002
}

variable "client_template_id" {
  description = "VM ID of the Windows 11 template"
  type        = number
  default     = 3003
}

variable "win11_iso_file" {
  description = "Windows 11 install ISO as shown in Proxmox, e.g. local:iso/win11.iso"
  type        = string
  default     = "local:iso/win_11.iso"
}

variable "dc_name" {
  description = "Domain controller VM name"
  type        = string
  default     = "lab-dc01"
}

variable "dc_vm_id" {
  description = "Domain controller VM ID"
  type        = number
  default     = 200
}

variable "clients" {
  description = "Client VMs, keyed by hostname, valued by VM ID. Add a client by adding a line or remove one by deleting its line like `lab-pcXX = 2XX` to the map."
  type        = map(number)
  default = {
    lab-pc01 = 201
    lab-pc02 = 202
  }
}
