# Virgo-Core Documentation

This is the index of the current documentation. Dated records, such as plans, audits and reviews, are in
[history/](history/README.md) and are not kept current.

## Start Here

New to Virgo-Core? Read these documents in order:

1. **[ARCHITECTURE.md](ARCHITECTURE.md)** - Hardware, network, and storage for the Matrix, Nexus, and Quantum clusters
2. **[design/ansible-philosophy.md](design/ansible-philosophy.md)** - Core design principles: Roles = Components,
   Playbooks = Workflows
3. **[getting-started/prerequisites.md](getting-started/prerequisites.md)** - What you need before the first deployment

## Getting Started

- **[getting-started/prerequisites.md](getting-started/prerequisites.md)** - Hardware, network, and software needs
- **[getting-started/installation.md](getting-started/installation.md)** - Development environment setup with mise, uv,
  Ansible, and Infisical
- **[getting-started/first-deployment.md](getting-started/first-deployment.md)** - Deploy a three-node Proxmox cluster
  with CEPH storage
- **[getting-started/agent-vm.md](getting-started/agent-vm.md)** - Start and steer Claude Code sessions on the agent VM
  from a phone, a browser or Claude Desktop

## Infrastructure

- **[ARCHITECTURE.md](ARCHITECTURE.md)** - Hardware, network, and storage specifications for all three clusters
- **[diagrams/infrastructure-overview.md](diagrams/infrastructure-overview.md)** - Topology diagrams. For what
  runs where, use [ARCHITECTURE.md](ARCHITECTURE.md)
- **[diagrams/switch-topology.md](diagrams/switch-topology.md)** - Switch ports, link speeds, and VLANs per node
- **[decisions/](decisions/README.md)** - Architecture decision records
- **[core/goals.md](core/goals.md)** - Project goals and v1.0.0 results, November 2025
- **[design/2025-11-25-ipam-dns-stack-design.md](design/2025-11-25-ipam-dns-stack-design.md)** - Approved design for
  NetBox and PowerDNS. Not built yet
- **[core/netbox-powerdns.md](core/netbox-powerdns.md)** - Background on NetBox with PowerDNS

## Ansible Design

- **[design/ansible-philosophy.md](design/ansible-philosophy.md)** - Fundamental design principles: component-based
  roles, workflow playbooks, declarative configuration
- **[design/ansible-role-design.md](design/ansible-role-design.md)** - Role structure patterns, testing, documentation
  standards
- **[design/ansible-playbook-design.md](design/ansible-playbook-design.md)** - Playbook orchestration, inventory
  management, secrets handling with Infisical
- **[design/ansible-design-patterns.md](design/ansible-design-patterns.md)** - Implementation patterns, anti-patterns,
  and review checklist
- **[design/proxmenux-integration.md](design/proxmenux-integration.md)** - ProxMenux features already in the roles, and
  candidates for later

## Role Guides

Usage guides for the roles under `ansible/roles/`. The role's `defaults/` and `tasks/` remain the source of truth.

- **[roles/system_user.md](roles/system_user.md)** - Linux users, SSH keys, and sudo
- **[roles/proxmox_access.md](roles/proxmox_access.md)** - Proxmox users, groups, tokens, and ACLs
- **[roles/proxmox_network.md](roles/proxmox_network.md)** - Bridges, VLANs, and jumbo frames
- **[roles/proxmox_repository.md](roles/proxmox_repository.md)** - Proxmox and CEPH APT repositories
- **[roles/proxmox_cluster.md](roles/proxmox_cluster.md)** - Cluster formation and Corosync
- **[roles/proxmox_ceph.md](roles/proxmox_ceph.md)** - CEPH OSDs, pools, and health checks

The other roles have only the README in their own folder.

## External References

- **[core/references.md](core/references.md)** - Links to documentation for Proxmox, CEPH, Ansible, NetBox, PowerDNS,
  and Infisical

## Contributing

When creating new documentation:

1. Place it in the folder that fits: `getting-started/`, `core/`, `design/`, `diagrams/`, `decisions/`, or `roles/`
2. Place a plan that is still to be built in `design/`, and move it to `history/plans/` once it is done or dropped
3. Place other dated documents, such as reviews and audits, in the matching folder under `history/`
4. Follow Strunk and White's *Elements of Style*: active voice, positive form, concrete language, no needless words
5. Add current pages to this index
