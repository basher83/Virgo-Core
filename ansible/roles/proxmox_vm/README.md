# proxmox_vm

Clone a VM from a cloud-init template on the same Proxmox node, set its CPU, memory, disk and login, and start it.

The role runs `qm` and `pvesh` on the node, so it needs SSH with sudo and no API token. It can be repeated: an
existing VM is kept, settings that drifted are corrected, and the disk is only ever grown.

It stops before changing anything when:

- the VM ID already belongs to another guest anywhere in the cluster
- the VM would leave the node less than `proxmox_vm_host_reserve` MiB of RAM, counting every other running guest at
  its full limit

It sets `proxmox_vm_address` (the VM's IPv4 address, from the guest agent) and `proxmox_vm_created` for later tasks.
In check mode a VM that doesn't exist yet has no address.

Variables are described in [defaults/main.yml](defaults/main.yml). The required ones are `proxmox_vm_id`,
`proxmox_vm_name`, `proxmox_vm_template_id` and `proxmox_vm_ssh_keys`.
