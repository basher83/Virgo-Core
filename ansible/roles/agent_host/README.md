# agent_host

Turn an Ubuntu 24.04 VM into a host for coding agents that run builds. Used by
[create-agent-vm.yml](../../playbooks/create-agent-vm.yml), which also creates the VM and installs Docker.

It installs compilers, mise, Claude Code, Codex, Tailscale and Rex, and creates an unprivileged `agent` user with
`~/repos`. Language toolchains come from each repository's `mise.toml`. Variables are in
[defaults/main.yml](defaults/main.yml).

Every Claude Code and Codex session is traced to Phoenix, with its prompts, tool commands and tool output. No variable
turns that off, and a run switches it back on if an agent has switched it off. If a VM on the tailnet can't deliver
traces, a run stops before it changes anything there.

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
- Let the tag open Phoenix (`agent_host_phoenix_endpoint`) on port 443, and let your own login reach the tag over SSH.
  The [VM guide](../../../docs/getting-started/agent-vm.md#1-allow-the-login-in-tailscale) has an example of the
  second.
- To give the VM a GitHub login without typing one in, put a fine-grained token in Infisical under `/quantum`, limited
  to the build repositories, and set `agent_host_github_token_secret` to its name.

Each run gives the `agent` user the Git name and email from your global Git config on the machine that runs the
playbook. If that has none, the VM keeps what it had, and an agent on a new VM can't commit. In that case, set
`agent_host_git_name` and `agent_host_git_email`.

The VM reaches Phoenix over the tailnet, so a VM that hasn't joined gets its user and tools first, and is checked right
after the join. Without `TAILSCALE_AUTH_KEY`, a new VM isn't created at all.

A dry run (`--check`) covers the guest only after one real run has finished. Before that it checks the VM and says
where it stopped.

## After the first run

The rest needs a person, because it is about signing in and trusting a repository.
[Work on the Agent VM](../../../docs/getting-started/agent-vm.md)
has every step, from the first login to a traced session you steer from your phone or a browser.

For Codex, run `codex login --device-auth` as the `agent` user and open the link it prints.

To open terminals on the VM from Rex on another machine, add it to that machine's hosts:

```bash
rex hosts add agent-mable ssh://agent@agent-mable
```
