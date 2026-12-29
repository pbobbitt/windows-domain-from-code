# Building a Windows Domain from Code

**A working Windows domain in about 30 minutes, with one script.** Terraform creates the machines, and Ansible turns them into a small office network that's ready for testing.

<a href="https://www.linkedin.com/in/patrickbobbitt"><img src="https://raw.githubusercontent.com/pbobbitt/pbobbitt/main/assets/badges/linkedin-profile.png" height="20" alt="LinkedIn"></a> <a href="mailto:patrickbobbitt.tech+github@gmail.com"><img src="https://raw.githubusercontent.com/pbobbitt/pbobbitt/main/assets/badges/email.png" height="20" alt="Email"></a> <a href="https://www.credly.com/users/patrick-bobbitt"><img src="https://raw.githubusercontent.com/pbobbitt/pbobbitt/main/assets/badges/top-certs.png" height="20" alt="My top certifications"></a>

<p align="center"><img src="assets/lab-architecture.png" width="90%" alt="Terraform clones two templates into three virtual machines on Proxmox, then Ansible turns them into the pcdc.test domain"></p>

<p align="center">
<img src="https://raw.githubusercontent.com/pbobbitt/pbobbitt/main/assets/badges/terraform.png" height="20" alt="Terraform">
<img src="https://raw.githubusercontent.com/pbobbitt/pbobbitt/main/assets/badges/ansible.png" height="20" alt="Ansible">
<img src="https://raw.githubusercontent.com/pbobbitt/pbobbitt/main/assets/badges/proxmox.png" height="20" alt="Proxmox">
<img src="https://raw.githubusercontent.com/pbobbitt/pbobbitt/main/assets/badges/windows-server-2019.png" height="20" alt="Windows Server 2019">
<img src="https://raw.githubusercontent.com/pbobbitt/pbobbitt/main/assets/badges/windows-11.png" height="20" alt="Windows 11">
</p>

## New labs start from code, not from scratch

I sandbox a lot, and each new lab used to mean setting up Windows machines by hand. Now the setup is saved as code, so I can change the names, the addresses or the number of PCs and build a separate lab from the same starting point.

Snapshots are great for rewinding one lab. This is for starting the next one. I also wanted real practice with Terraform and Ansible.

It has already paid off. I used it to practice a DC migration before doing it on the real production server, and the real move went smoothly.

## Two templates become three machines and one domain

* **`lab-dc01` (VM 200):** the Windows server that runs the `pcdc.test` domain, always at `10.50.0.10`
* **`lab-pc01` (VM 201) and `lab-pc02` (VM 202):** Windows 11 PCs, joined to the domain, with DHCP addresses
* **`srogers` and `tstark`:** test users with sample documents in their profiles

I built the two templates by hand once, then added them to Terraform as resources with `prevent_destroy = true`, which stops Terraform from deleting them.

<p align="center"><img src="assets/lab-pool.png" width="90%" alt="The Lab pool in Proxmox, with three virtual machines and the two templates they came from"></p>

## Terraform builds the machines, then Ansible sets them up

1. **Terraform** copies the templates into three VMs. This is the slow part, about 18-20 minutes.
2. **Ansible** gives the server a permanent IP address.
3. **Terraform** runs again and updates `hosts.yml`, the file Ansible reads, with the server's new address.
4. **Ansible** promotes the server to a domain controller, joins the PCs to the domain, then adds the domain users and their sample files.

<p align="center"><img src="assets/build-lab-sequence.png" width="85%" alt="Build sequence: the script runs Terraform, then Ansible sets the static IP, then Terraform updates the IPs, then Ansible builds the domain"></p>

**The tricky part is step 2.** Changing a server's address cuts off the connection you're using to change it. So Ansible schedules the change for 20 seconds later, then waits for the server to answer at its new address.

## Terraform can only touch the lab

I made a separate Proxmox user just for Terraform, with an expiry date and only the roles it needs. It has no access to VMs outside the `Lab` pool. It's the same idea as a least-privilege IAM role on AWS.

<details><summary><picture><img src="assets/plus.png" height="18" align="absmiddle" alt=""></picture> <b>See the exact permissions</b></summary>

| Where | Role | What it's for |
|---|---|---|
| The `Lab` resource pool | `PVEAdmin` | Creating and managing the lab VMs |
| The network zone | `PVESDNUser` | Connecting VMs to the network |
| VM disk storage | `PVEDatastoreUser` | Making space for VM disks |
| Local storage | `PVEDatastoreAdmin` | Managing files on that one storage |

</details>

Terraform signs in with an API token that's read from an environment variable, so it's never saved in the code. The Windows password is encrypted with Ansible Vault.

## It works from the first clone to user sign-in

Here's how the Ansible setup ends. Nothing failed on any of the three machines:

```text
PLAY RECAP *********************************************************************
lab-dc01  : ok=6   changed=4  unreachable=0  failed=0  skipped=0  rescued=0  ignored=0
lab-pc01  : ok=11  changed=8  unreachable=0  failed=0  skipped=0  rescued=0  ignored=0
lab-pc02  : ok=11  changed=8  unreachable=0  failed=0  skipped=0  rescued=0  ignored=0
```

When a test user signs in to a PC for the first time, the sample files are already there:

<p align="center"><img src="assets/first-sign-in.gif" width="80%" alt="Test user tstark signing in to a lab PC for the first time and opening the sample files in Documents"></p>
<p align="center"><em>First sign-in with a domain joined profile.</em></p>

<details><summary><picture><img src="assets/plus.png" height="18" align="absmiddle" alt=""></picture> <b>See the users in Active Directory and the PC on the domain</b></summary>

<p align="center"><img src="assets/ad-users.png" width="75%" alt="Test users srogers and tstark in Active Directory Users and Computers"></p>
<p align="center"><img src="assets/pc-signin.png" width="75%" alt="PowerShell on lab-pc02 showing the signed-in user is pcdc\tstark, next to the sample files"></p>

</details>

## Two problems I ran into, and how I fixed them

**Removing one PC also affected the next one.** I first numbered the VMs with Terraform's `count`, which tracks them by position. Taking out 202 meant 203 was affected too. I switched to a list of names and IDs, so each VM stands on its own. Automatic numbering would have been nice, but it was cosmetic, so I stopped there.

**Ansible tried the new address before the server had moved.** The server's IP change is scheduled for 20 seconds later, so Ansible's own connection doesn't get cut off halfway through. But Ansible gathers facts before it runs any tasks, so it tried the new address right away and failed with "No route to host". I turned off fact gathering for that step, so now it waits for the server first.

## I chose simple over production-ready

This is a throwaway lab for one person, so I made choices I wouldn't make for a real company network.

| What I chose | What I get | What I give up |
|---|---|---|
| Templates built by hand | One template, many copies, like an AMI on AWS | I have to update the templates by hand |
| The private network I already had | No extra network to build. It can't be reached from the internet | The lab isn't separated from other machines on that network |
| Terraform state on my PC | Nothing extra to set up | Only I can manage the lab, and only from that PC |
| WinRM over HTTP and one lab password | Less to set up on each VM | It isn't safe for a real domain |

I also left out Entra Connect, which syncs users to Microsoft's cloud. The setup I was modeling didn't use it, and I can add it if a later lab needs it.

## You can build your own

<details><summary><picture><img src="assets/plus.png" height="18" align="absmiddle" alt=""></picture> <b>Where everything lives</b></summary>

| Path | What it does |
|---|---|
| `main.tf`, `variables.tf`, `templates.tf`, `inventory.tf` | Terraform: the VMs, the templates and the generated Ansible inventory |
| `ansible/site.yml` | Runs the DC promotion, domain join, user creation and profile setup |
| `ansible/playbooks/dc_static_ip.yml` | Sets the DC's static IP with a one-time scheduled task |
| `ansible/inventory/group_vars/` | Lab settings, plus the encrypted `vault.yml` you create |
| `scripts/build-lab.sh` | Runs the whole build in order |

</details>

<details><summary><picture><img src="assets/plus.png" height="18" align="absmiddle" alt=""></picture> <b>What you need</b></summary>

* A Proxmox server and an API token. Use a limited user instead of root.
* Two sysprepped templates: Windows Server (ID 3002) and Windows 11 (ID 3003). Both need the QEMU guest agent and WinRM turned on. They're listed in `templates.tf`, so import them with `terraform import` before the first build.
* Terraform, Ansible and `pywinrm`. I run them from WSL.
* The Ansible collections: `ansible-galaxy collection install -r ansible/collections/requirements.yml`

</details>

<details><summary><picture><img src="assets/plus.png" height="18" align="absmiddle" alt=""></picture> <b>Build it</b></summary>

The addresses and names in this repo are examples. Change them in `variables.tf` and `ansible/inventory/group_vars/all/lab.yml`.

Create the encrypted password file. `ansible/vault.example.yml` shows what goes in it.

```bash
cd ansible
ansible-vault create inventory/group_vars/windows/vault.yml
cd ..
```

Then run the build. It asks you to approve the Terraform plan and enter the vault password.

```bash
read -rs -p "Token: " PROXMOX_VE_API_TOKEN; export PROXMOX_VE_API_TOKEN
terraform init
bash scripts/build-lab.sh
```

To skip the test users, add `--skip-tags test-users` to the last command.

</details>

<details><summary><picture><img src="assets/plus.png" height="18" align="absmiddle" alt=""></picture> <b>Add a PC</b></summary>

Add a name and ID to `clients` in `variables.tf`, then run the build again.

<p align="center"><img src="assets/add-a-pc.gif" width="95%" alt="Adding lab-pc03 and lab-pc04 to the clients list in variables.tf"></p>

</details>

<details><summary><picture><img src="assets/plus.png" height="18" align="absmiddle" alt=""></picture> <b>Tear it down</b></summary>

This deletes the lab VMs and keeps the templates:

```bash
terraform destroy -target=proxmox_virtual_environment_vm.dc -target=proxmox_virtual_environment_vm.client
```

</details>

## Let's connect

I'm always happy to talk about cloud, networking or homelabs.

<a href="https://www.linkedin.com/in/patrickbobbitt"><img src="https://raw.githubusercontent.com/pbobbitt/pbobbitt/main/assets/badges/linkedin-profile.png" height="20" alt="LinkedIn"></a> <a href="mailto:patrickbobbitt.tech+github@gmail.com"><img src="https://raw.githubusercontent.com/pbobbitt/pbobbitt/main/assets/badges/email.png" height="20" alt="Email"></a>
