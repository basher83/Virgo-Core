---
title: Claude Desktop on the Agent VM
description: Run Claude Code on the agent VM from Claude Desktop on your Mac, and leave tasks running there
---

# Claude Desktop on the Agent VM

Work in Claude Desktop on your Mac while Claude Code runs on the agent VM, with that machine's cores, Docker and
repositories. You can close the laptop and the task can keep going.

> **Status, 2026-12-25:** the VM has not been built, so nobody has followed this guide against it. The steps come from
> the playbook, Claude's docs and Tailscale's docs. [First-connection checks](#first-connection-checks) lists what is
> still open. Delete this note once those pass.

The guide uses `agent-mable`, the VM's default name. A VM built on another node is `agent-<node>`.

## Pick the right way in

| You want to | Use |
| --- | --- |
| Work from the Mac, with diffs, a terminal and files in one window | An SSH session in Claude Desktop (this guide) |
| Start or steer work from your phone or a browser | [Remote Control](https://code.claude.com/docs/en/remote-control) |
| Run something for longer than six hours with the Mac closed | Remote Control |

You start an SSH session from Desktop and return to it there. Remote Control runs as a service on the VM, with the VM's
own Claude sign-in, so it doesn't need the Mac. Set it up with the last step of
[After the first run](../../ansible/roles/agent_host/README.md#after-the-first-run). You can use both.

## Set up once

You need a VM that [create-agent-vm.yml](../../ansible/playbooks/create-agent-vm.yml) has finished configuring, and
Tailscale and Claude Desktop on the Mac.

### 1. Allow the login in Tailscale

The playbook turns on Tailscale SSH and joins the VM with a tag. Tailscale's default SSH rule covers only your own
untagged devices, so the tailnet policy needs two entries for the tag: one for the network and one for SSH. Add them to
the lists you already have, with your own login and tag:

```json
{
  "grants": [
    { "src": ["you@example.com"], "dst": ["tag:agent-vm"], "ip": ["tcp:22"] }
  ],
  "ssh": [
    { "action": "accept", "src": ["you@example.com"], "dst": ["tag:agent-vm"], "users": ["agent"] }
  ]
}
```

`accept` lets Desktop reconnect without asking you. `check` is stricter: it makes you sign in again, every 12 hours by
default, and Desktop can't reconnect to a long task until you do. See
[Tailscale SSH](https://tailscale.com/docs/features/tailscale-ssh).

### 2. Name the VM in your SSH config

On the Mac, add this to `~/.ssh/config`, or to a file in `~/.ssh/config.d/` if your config includes that folder:

```text
Host agent-mable
  User agent
```

This relies on MagicDNS. Without it, add a `HostName` line with the VM's Tailscale address.

### 3. Connect once from a terminal

Print the VM's host key fingerprints, which Tailscale hands to your Mac separately from the connection you're checking:

```bash
tailscale status --json |
  jq -r '.Peer[] | select(.HostName == "agent-mable") | .sshHostKeys[]?' |
  ssh-keygen -lf -
```

Then connect, and answer `yes` only if the fingerprint matches one of them:

```bash
ssh agent-mable 'command -v kubectl; df -h ~'
```

Expect a path ending in `mise/shims/kubectl`, and at least 1 GB free for what Desktop installs.

### 4. Add the VM to Claude Desktop

1. In the **Code** tab, open the environment selector and choose **Add SSH connection**. It may be under
   **Other machines**.
2. Enter `agent-mable` as the **SSH host**. Leave the key and port empty.
3. Select **Test connection**, then **Add SSH connection**.
4. Choose a folder in `~/repos`, such as `~/repos/my-repo`. On a new VM that directory is empty, so clone a repository
   first with step 3 of [After the first run](../../ansible/roles/agent_host/README.md#after-the-first-run). A private
   one needs [GitHub access](#5-add-what-doesnt-come-along) before that.

Desktop puts its own copy of Claude Code and a helper in `~/.claude/remote/` on the VM, and keeps them current. That
copy is separate from the `claude` command the playbook installs. When Desktop's release notes say SSH hosts need a new
Claude Code version, they mean hosts where you install that copy yourself. This playbook doesn't, so there is no version
to pin.

### 5. Add what doesn't come along

Desktop signs Claude Code in for you and copies most of your plugins and your Claude account's skills. The rest has to
be on the VM, in the `agent` user's home:

| Item | On the VM |
| --- | --- |
| Git name and email | Step 2 of [After the first run](../../ansible/roles/agent_host/README.md#after-the-first-run) |
| GitHub access | `gh auth status` should show a login. If not, set `agent_host_github_token_secret` and run the playbook again |
| Skills in `~/.claude/skills/` | Copy the folder |
| Settings and hooks in `~/.claude/settings.json` | Copy what you need, and fix the script paths |
| MCP servers in `~/.claude.json` or `.mcp.json` | Add them, and install the commands they run |

Your Mac's SSH agent isn't forwarded, so Git on the VM can't use the keys on your Mac. Clone with `https://` addresses,
which use the VM's GitHub login.

> **What the VM holds:** Desktop leaves a Claude sign-in there that can last up to 30 days. Anyone who takes over the VM
> can act as you in Claude, and while you're connected can use some of Claude's tools on your Mac. To revoke it, log out
> the **Claude desktop app** entries at claude.ai under **Settings > Account**.

## Everyday use

1. In the **Code** tab, pick `agent-mable` and the repository's folder.
2. Pick a permission mode, type the task and press Enter.
3. Archive the session when you're done with it. Until then its Claude Code process stays in the VM's memory.

- **One session per checkout:** a session edits the folder you chose. For a second one in the same repository, turn on
  **Worktree** before you start it.
- **Beside Remote Control:** the session its service opens at startup works in the repository's folder too, so leave
  that one idle while Desktop uses the folder. Sessions you start from the phone get their own worktrees.
- **Heavy builds:** ask for `build-slot mise run ci`, so full builds from several sessions take turns.
- **Dev servers:** to open the VM's port 3000 on the Mac, run `ssh -N -L 3000:localhost:3000 agent-mable` in a terminal,
  then open `http://localhost:3000`.

## Leave a task running

Before you close the laptop:

1. Install any waiting Desktop update. Desktop can't always reconnect to a task that was running when it updated.
2. Start the session with **Worktree** off. Edits in a worktree can fail while Desktop is disconnected.
3. Choose **Auto** mode or add allow rules, so the task doesn't stop at a question.
4. Send your last message, then wait two minutes after Claude starts to respond. Desktop renews the sign-in then.

That covers about six hours. Some plans get a sign-in that lasts up to 30 days, but Desktop doesn't show whether you
have it. For longer work, use Remote Control, or keep the Mac awake, open and online.

Connectors and new workflows can fail while Desktop is away. Archiving the session or restarting the VM stops the task.

To pick it up again, open the session in Desktop. If it stopped, select **Try again** or send a message. Don't run
`claude --resume` for it on the VM while it may still be running, because both would write to one conversation.

Claude's docs keep the current limits:
[Leave a task running](https://code.claude.com/docs/en/desktop-ssh#leave-a-task-running).

## When something fails

Try `ssh -v agent-mable` in a terminal first. If that fails too, the problem is in the network or the login, not in
Desktop.

| What you see | What to do |
| --- | --- |
| Host not found, or no answer | Check that the VM is running and that Tailscale is connected on the Mac, then run `tailscale ping agent-mable` |
| Login refused | Compare the policy with [step 1](#1-allow-the-login-in-tailscale): your login, the VM's tag and the user `agent` |
| `ssh` prints a sign-in link | The SSH rule uses `check`. Open the link, then try Desktop again |
| Tailscale is the problem, and you're at home | Use `agent@<the VM's LAN address>`. That reaches the VM's own SSH server, which accepts the key the playbook installed |
| Host key changed | Expected only after a rebuild. Compare the new fingerprint as in [step 3](#3-connect-once-from-a-terminal). If it matches, run `ssh-keygen -R agent-mable` and connect again. If not, don't connect |
| `Remote setup failed` | Check for 1 GB free in the home directory, then select **View details** |
| `codex`, `kubectl` or a toolchain isn't found | Run it through mise: `mise exec -- kubectl version --client`. See the third [check](#first-connection-checks) |
| `git push` fails | Run `gh auth status` on the VM |
| The session stopped when its sign-in ended | Select **Try again**, or send a message |

For any other message, search
[Troubleshoot SSH sessions](https://code.claude.com/docs/en/desktop-ssh-troubleshooting) for its text.

## First-connection checks

Run these once the VM exists, then replace each row with what happened.

| Check | What is known | What is open |
| --- | --- | --- |
| `ssh agent-mable` logs in as `agent` | Tailscale needs a network rule and an SSH rule for a tagged machine | Whether the tailnet policy has them. It isn't in this repository |
| **Test connection** passes, and the first session starts | Desktop needs SFTP, and Tailscale SSH provides it | Neither vendor documents the two together |
| In a session, Claude finds `kubectl` with `command -v kubectl` | The role adds mise's tools in `~/.profile`. In an Ubuntu 24.04 container, a login shell, which Tailscale SSH uses for commands, found them. A plain OpenSSH command, as on the LAN address, didn't | Which environment Desktop's helper gives Claude |
| A 10-minute task finishes with the Mac's lid closed | Ubuntu 24.04 leaves a user's processes running after logout by default | Whether that holds for a session that came in through Tailscale SSH |
