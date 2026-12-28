# CLAUDE.md

Agent guidance for Virgo-Core. Keep this file short and operational; link to canonical files instead of duplicating facts that drift.

## What this repo is

Virgo-Core is IaC/config management for the Matrix Proxmox cluster:

- Ansible configures Proxmox hosts, networking, access, clustering, templates, LXC, tuning, and CEPH under `ansible/`.
- Matrix nodes are Foxtrot, Golf, and Hotel.

## Canonical sources

- Tool pins: `.mise.toml` — do not hardcode tool versions in docs or guidance.
- Python compatibility: `pyproject.toml` and per-script inline metadata.
- Ansible dependencies: `ansible/requirements.yml`.
- Ansible inventory/config: `ansible/inventory/` and `ansible/ansible.cfg`.
- Project docs index: `documentation/README.md`.

## Non-negotiable conventions

- Run Ansible through `uv run`.
- Prefer `mise run <task>` for repo automation; check `.mise.toml` before inventing commands.
- Do not commit plaintext secrets. Use Infisical/local env only as intended.
- Keep docs pointed at canonical files instead of copying tool versions, role lists, or command details.

## Ansible

Roles live under `ansible/roles/`; inspect the role defaults/tasks for truth before changing docs or examples.

Operational patterns:

- Run from `ansible/` when using its `ansible.cfg`, or pass `-i ansible/inventory/...` explicitly from repo root.
- Inventory should use hostnames matching SSH config entries, not duplicated IP/key data.
- SSH config is local and modular under `~/.ssh/config.d/`; keys are managed via 1Password.

## Checks on a pull request

A run's own output is the evidence. Attach it to the pull request instead of retyping its results into a table.
For a playbook run, dry or real, or a script in `ansible/tests/`, save the output as it runs:

```bash
set -o pipefail
CHECK=1 mise run ansible:create-agent-vm 2>&1 | tee /tmp/create-agent-vm.txt
```

- Leave out `-v`. From `-v` up, Ansible prints what each task returned. For the Tailscale status, that includes
  public IPs, device names and people's emails.
- Publish the file as a pull request artifact, by lab-mode's `references/pr-artifacts.md`. In `## Verification`,
  give the verdict, where it ran and the link.
- Set `no_log` on every task that handles a secret. Without it, `--diff` prints a template's content, and `CHECK=1`
  turns `--diff` on.
- If a run without `-v` still prints something that can't be published, fix the task and run it again. Never edit
  the output.
- Linters and CI need no artifact, because the Checks tab shows them. A one-line probe over SSH needs a sentence.

## Documentation hygiene

When updating docs:

- Prefer “installed/managed by mise; see `.mise.toml`” over hardcoded versions.
- Prefer links to role defaults/tasks over copied variable tables unless generated.
- Mark planned architecture as planned; do not present NetBox/PowerDNS automation as implemented unless code exists.
- Validate paths and commands against the repo before publishing.

## Useful docs

- `documentation/README.md` — start here / documentation index.
- `documentation/core/infrastructure.md` — infrastructure reference.
- `documentation/core/goals.md` — goals and roadmap.
- `documentation/core/netbox-powerdns.md` — NetBox/PowerDNS architecture.
- `docs/archive/2025-11-v1.0/ansible-migration-plan.md` — historical Ansible migration plan.
