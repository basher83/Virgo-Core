# Virgo-Core Documentation

This directory contains comprehensive documentation for the Virgo-Core infrastructure automation project. This index
helps you find what you need quickly.

## Start Here

New to Virgo-Core? Read these documents in order:

1. **[core/goals.md](core/goals.md)** - Project objectives and v1.0.0 achievements
2. **[core/infrastructure.md](core/infrastructure.md)** - Hardware specifications, network topology, storage layout
3. **[design/ansible-philosophy.md](design/ansible-philosophy.md)** - Core design principles: Roles = Components, Playbooks = Workflows

## Core Documentation

Essential references you will consult regularly:

### Infrastructure Specifications

- **[core/infrastructure.md](core/infrastructure.md)** - Complete hardware, network, and storage specifications for
  the Matrix cluster (Foxtrot, Golf, Hotel nodes)
- **[core/goals.md](core/goals.md)** - Project roadmap, v1.0.0 achievements, v2.0.0 objectives

### Ansible Architecture

- **[design/ansible-philosophy.md](design/ansible-philosophy.md)** - Fundamental design principles: component-based
  roles, workflow playbooks, declarative configuration
- **[design/ansible-role-design.md](design/ansible-role-design.md)** - Role structure patterns, molecule testing, documentation standards
- **[design/ansible-playbook-design.md](design/ansible-playbook-design.md)** - Playbook orchestration, inventory
  management, secrets handling with Infisical
- **[design/ansible-design-patterns.md](design/ansible-design-patterns.md)** - Implementation patterns, anti-patterns,
  and review checklist

### Getting Started

- **[getting-started/prerequisites.md](getting-started/prerequisites.md)** - Hardware, network, and software requirements
- **[getting-started/installation.md](getting-started/installation.md)** - Development environment setup with mise, uv,
  Ansible, and Infisical
- **[getting-started/first-deployment.md](getting-started/first-deployment.md)** - Deploy a three-node Proxmox cluster
  with CEPH storage
- **[getting-started/agent-vm-claude-desktop.md](getting-started/agent-vm-claude-desktop.md)** - Run Claude Code on the
  agent VM from Claude Desktop on a Mac

### Role Guides

Usage guides for the roles under `ansible/roles/`. The role's `defaults/` and `tasks/` remain the source of truth.

- **[roles/system_user.md](roles/system_user.md)** - Linux users, SSH keys, and sudo
- **[roles/proxmox_access.md](roles/proxmox_access.md)** - Proxmox users, groups, tokens, and ACLs
- **[roles/proxmox_network.md](roles/proxmox_network.md)** - Bridges, VLANs, and jumbo frames
- **[roles/proxmox_repository.md](roles/proxmox_repository.md)** - Proxmox and CEPH APT repositories
- **[roles/proxmox_cluster.md](roles/proxmox_cluster.md)** - Cluster formation and Corosync
- **[roles/proxmox_ceph.md](roles/proxmox_ceph.md)** - CEPH OSDs, pools, and health checks

### Integration Architecture

- **[core/netbox-powerdns.md](core/netbox-powerdns.md)** - NetBox as IPAM source of truth, PowerDNS automation, DNS naming conventions

### External References

- **[core/references.md](core/references.md)** - Comprehensive bibliography of tools, projects, documentation for
  Proxmox, CEPH, Ansible, NetBox, PowerDNS, Infisical

## Planning Documents

Active planning and brainstorming:

- **[brainstorming/next-features-2025-11.md](../docs/brainstorming/next-features-2025-11.md)** - Roadmap for v2.0.0
  development: NetBox integration, VM provisioning pipeline, documentation enhancement
- **[brainstorming/documentation-audit-2025-11.md](../docs/brainstorming/documentation-audit-2025-11.md)** - Documentation
  reorganization analysis and implementation plan

## Quick Reference Guide

### When to Read What

**Starting a new Ansible role?**

1. Read [design/ansible-philosophy.md](design/ansible-philosophy.md) for principles
2. Review [design/ansible-role-design.md](design/ansible-role-design.md) for structure
3. Check archived migration plan for examples

**Configuring infrastructure?**

1. Consult [core/infrastructure.md](core/infrastructure.md) for specifications
2. Check [core/goals.md](core/goals.md) for gotchas

**Setting up NetBox and DNS?**

1. Read [core/netbox-powerdns.md](core/netbox-powerdns.md) for architecture
2. Review [core/references.md](core/references.md) for external documentation

**Looking for tool documentation?**

1. Check [core/references.md](core/references.md) for links to Proxmox, CEPH, Ansible, NetBox, PowerDNS

**Evaluating design decisions?**

1. Review [design/ansible-philosophy.md](design/ansible-philosophy.md) for core principles
2. Check archived ProxSpray analysis for pattern comparisons

## Archive Directory

The `archive/` directory preserves historical documents that informed current designs:

### v1.0.0 Completion Archive (2025-11)

- **[archive/2025-11-v1.0/](../docs/archive/2025-11-v1.0/)** - Ansible migration documents, comprehensive testing results,
  ProxSpray analysis, skills planning, PR reviews
  - Migration plan and completion reports
  - Testing validation results
  - Code review documents
  - See `archive/2025-11-v1.0/README.md` for detailed index

### Early Research (2025-10)

- **[archive/2025-10-23/](../docs/archive/2025-10-23/)** - Early research summaries, role validation studies, improvement plans

These documents provide historical context but are superseded by current documentation. Consult them when researching
design evolution or implementation details from v1.0.0 development.

## Documentation Standards

All documentation follows Strunk and White's *Elements of Style*:

- Active voice
- Positive form
- Concrete language
- Omit needless words

These principles ensure clarity and precision across all documents.

## Document Organization

### By Category

**Getting Started**: `getting-started/`

**Role Guides**: `roles/`

**Core Specifications**: `core/goals.md`, `core/infrastructure.md`, `core/netbox-powerdns.md`, `core/references.md`

**Ansible Design**: `design/`

**Active Planning**: `brainstorming/next-features-2025-11.md`, `brainstorming/documentation-audit-2025-11.md`

**Historical Context**: `archive/2025-10-23/`, `archive/2025-11-v1.0/`

### By Status

**Foundational** (read first): `core/goals.md`, `core/infrastructure.md`, `design/ansible-philosophy.md`

**Active Reference**: All files in `core/`, `design/`, `getting-started/`, and `roles/`

**Active Planning**: All files in `brainstorming/`

**Historical**: All files in `archive/`

## Contributing

When creating new documentation:

1. Place specifications in `core/`
2. Place design documentation in `design/`
3. Place active planning in `brainstorming/`
4. Place setup and onboarding guides in `getting-started/` and role usage guides in `roles/`
5. Follow Elements of Style principles
6. Update this README to include the new document

When work completes:

1. Archive implementation plans to `archive/YYYY-MM-version/`
2. Create archive README with context
3. Update main README to reflect changes

## Questions?

- Check [core/references.md](core/references.md) for links to external documentation
- Review [design/ansible-philosophy.md](design/ansible-philosophy.md) for design principles
- Consult [core/infrastructure.md](core/infrastructure.md) for specifications
- Browse [archive/](../docs/archive/) for historical context on completed work
