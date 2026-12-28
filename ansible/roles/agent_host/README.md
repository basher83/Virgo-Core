# agent_host

Turn an Ubuntu 24.04 VM into a host for coding agents that run builds. Used by
[create-agent-vm.yml](../../playbooks/create-agent-vm.yml), which also creates the VM and installs Docker.

It installs compilers, mise, Claude Code, Codex, Tailscale and Rex, and creates an unprivileged `agent` user with
`~/repos`. Language toolchains come from each repository's `mise.toml`. Variables are in
[defaults/main.yml](defaults/main.yml).

The `agent` user is in the `docker` group, which amounts to root on the VM. The VM is the security boundary, so keep
credentials with wider access off it.

## Sizing

The playbook gives the VM 16 vCPU, 22 GiB of RAM and 300 GB on `local-lvm`.

- **Host:** a Quantum node has 31.1 GiB usable. With no guests, Mable used 3 GiB on average and 4 GiB at most over
  the four weeks to 2026-12-23, so 22 GiB leaves it about 5 GiB for QEMU and page cache at its busiest.
- **Builds:** a cold full CI run of the largest Rust workspace peaked at 4.6 GiB. With 1 GiB for the system and an
  assumed 1 GiB for each of five agents, three of those fit at once.

`build-slot` holds builds to that number. It runs a command in one of three slots and waits while all are taken:

```bash
build-slot mise run ci
```

Nothing forces agents to use it, so add it to the instructions they read. For more than five agents, build a second
VM on another node with `-e target_host=lloyd`. If its other guests push it past the memory reserve, the playbook
says so before it creates anything.

## Before the first run

- Set the Infisical variables described in the playbook header.
- Create a Tailscale auth key that is one-off, pre-approved and tagged, and export it as `TAILSCALE_AUTH_KEY`. The
  tag has to exist in the tailnet policy. A tag limits what the VM can reach only if the policy's grants do.
- Give your own login a grant and an SSH rule for that tag, or Tailscale SSH refuses you. The
  [Claude Desktop guide](../../../documentation/getting-started/agent-vm-claude-desktop.md#1-allow-the-login-in-tailscale)
  has an example.
- Optional: put a fine-grained GitHub token, limited to the build repositories, in Infisical and set
  `agent_host_github_token_secret` to its name.
- Optional: set `agent_host_phoenix_endpoint` to trace sessions. Prompt text and tool output stay out of the traces
  unless `agent_host_tracing_content` is true.

A dry run (`--check`) covers the guest only after one real run has finished. Before that it checks the VM and says
where it stopped.

## After the first run

These steps need a person, as the `agent` user:

1. Sign in with `claude auth login` and `codex login`. Remote Control needs a claude.ai login, not an API key.
2. Set the Git identity with `git config --global user.name` and `user.email`.
3. Clone a repository into `~/repos`, then run `mise trust` and `mise install` in it.
4. Run `claude remote-control` there once to trust the folder, then stop it and enable the service:

```bash
systemctl --user enable --now claude-remote-control@my-repo
```

To open terminals on the VM from Rex on another machine, add it to that machine's hosts:

```bash
rex hosts add agent-mable ssh://agent@agent-mable
```

To work on the VM from Claude Desktop on a Mac, follow
[Claude Desktop on the Agent VM](../../../documentation/getting-started/agent-vm-claude-desktop.md).
