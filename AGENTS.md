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
- Project docs index: `docs/README.md`. Dated plans, audits and reviews are in `docs/history/` and are not kept
  current.

## Non-negotiable conventions

- Run Ansible through `uv run`.
- Act on hosts through Ansible, not hand-written SSH or bash. Use the playbook or `mise` task if there is one. For a
  one-off, run a module ad hoc, such as `ansible.builtin.reboot`. A change that should last goes in a role or playbook.
- Never reboot a Proxmox node with an ad hoc command. The checks in `system-upgrade.yml` (Matrix, Ceph) and
  `system-upgrade-quantum.yml` (Quantum, quorum) have to run around it.
- Plain SSH is fine for a quick read-only look, or to test the connection itself. If Ansible can't do the job, say why
  before using something else.
- Prefer `mise run <task>` for repo automation; check `.mise.toml` before inventing commands.
- Do not commit plaintext secrets. Use Infisical/local env only as intended.
- Keep docs pointed at canonical files instead of copying tool versions, role lists, or command details.

## Ansible

Roles live under `ansible/roles/`; inspect the role defaults/tasks for truth before changing docs or examples.

Operational patterns:

- Run from `ansible/` when using its `ansible.cfg`, or pass `-i ansible/inventory/...` explicitly from repo root.
- `ansible/inventory/` holds each host's LAN address, the remote user and the SSH arguments. Nothing in
  `ansible/` may need a host entry in `~/.ssh/config`. Without one, a bare name such as `mable` resolves to Tailscale, so
  `ssh mable` doesn't test the route Ansible takes.
- Keys come from the controller's SSH agent, which is 1Password on the operator's Macs.
- On macOS, `uv run` has to go through mise too: use `mise run`, `mise exec -- uv run ansible-playbook ...`, or a
  shell where mise is active. `.mise.toml` sets `OBJC_DISABLE_INITIALIZE_FORK_SAFETY`, and macOS can kill Infisical
  lookups without it.
- Set `no_log` on every task that handles a secret. Without it, `--diff` can print the file that a task writes.

## Checks on a pull request

A run's own output is the evidence. Attach it to the pull request instead of retyping its results into a table.
For a playbook run, dry or real, or a script in `ansible/tests/`:

```bash
# Save the output as it runs, from a commit on the pull request, in a folder of its own
set -o pipefail
out=$(mktemp -d) && echo "$out"
CHECK=1 mise run ansible:create-agent-vm 2>&1 | tee "$out/run.txt"

# Read it all, then publish it unedited, from the same commit. This prints the artifact's number
{ echo '~~~~text'; cat "$out/run.txt"; echo '~~~~'; } > "$out/run.md"
gh api -X PUT repos/basher83/Virgo-Core/pulls/<pr>/artifacts/<name> --jq .number \
  -F body=@"$out/run.md" -f commit_oid="$(git rev-parse HEAD)"
```

- `CHECK=1` makes a dry run only where the task's entry in `.mise.toml` reads `CHECK`. The other tasks run for real.
- Leave out `-v`. From `-v` up, Ansible prints what each task returned. For the Tailscale status, that includes
  public IPs, device names and people's emails. A failed task prints its result even without `-v`.
- A secret, a public IP, a person's name or email, or a list of tailnet devices keeps the file off the pull request.
  Private-range addresses are fine. Never edit the file to get it through.
- Give facts first and reasoning last. The description opens with `## Verification`. Give the verdict there and a link
  to `https://github.com/basher83/Virgo-Core/pull/<pr>/artifacts/<number>`, or why a check that ran has no
  artifact.
- A claim about the change that no check proves goes next, under `## Not proven`, with the reason if its check could not
  run. Name the gap and stop. It blocks the merge until it is proven or the operator clears it. What a run after the
  merge has yet to show is a gap too. The run itself goes under `## Scope`.
- Then say where the checks ran and by whom under `## Environment`, one line per place and checker, such as
  `Cloud session, by the author: ansible-lint`. The author is whoever wrote the change, or the agent whose subagents
  wrote it. Others are `by a separate agent`, `by the operator` and `by CI`. Say who on every line. `## Verification`
  names a place only where one check's results differ by place. `## What changed` and `## Why` follow.
- For before and after runs, HTML reports and later pushes, see lab-mode's `references/pr-artifacts.md`. GitHub
  documents [the endpoint](https://docs.github.com/rest/pulls/artifacts).
- A CI result needs no artifact, because the Checks tab shows it. For a one-line probe or a linter run by hand, one
  sentence under `## Verification` replaces the artifact. It still gets its line under `## Environment`.

## Documentation hygiene

When updating docs:

- Prefer “installed/managed by mise; see `.mise.toml`” over hardcoded versions.
- Prefer links to role defaults/tasks over copied variable tables unless generated.
- Mark planned architecture as planned; do not present NetBox/PowerDNS automation as implemented unless code exists.
- Validate paths and commands against the repo before publishing.

## Useful docs

- `docs/README.md` — start here / documentation index.
- `docs/ARCHITECTURE.md` — infrastructure reference.
- `docs/core/goals.md` — project goals and v1.0.0 results.
- `docs/core/netbox-powerdns.md` — NetBox/PowerDNS background; planned, not deployed.
- `docs/history/archive/2025-11-v1.0/ansible-migration-plan.md` — historical Ansible migration plan.
