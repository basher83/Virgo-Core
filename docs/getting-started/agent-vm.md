---
title: Work on the Agent VM
description: Start and steer Claude Code sessions on the agent VM from your phone, a browser or Claude Desktop
---

# Work on the Agent VM

Claude Code runs on the VM, with its cores, Docker and repositories, and you work from your phone or a browser. The
sessions belong to the VM, so they keep going when you close your laptop.

This works through Claude Code's [Remote Control](https://code.claude.com/docs/en/remote-control). It runs as a service
on the VM and only makes outgoing connections.

> **Status, 2026-12-29:** steps 1 and 2 work from the Mac. Nobody has done the rest on the VM yet, and its sessions
> aren't known to be traced. [Issue #173](https://github.com/basher83/Virgo-Core/issues/173) tracks both.

The guide uses `agent-mable`, the VM's default name, and `my-repo` for your repository. A VM built on another node is
`agent-<node>`.

## Set up once

Start with a VM that [create-agent-vm.yml](../../ansible/playbooks/create-agent-vm.yml) has finished configuring, and a
Mac or Linux computer on the same tailnet. You need its terminal for these steps only. If `ssh agent@agent-mable`
already works there, stay in that session and go to step 3.

### 1. Allow the login in Tailscale

The VM joined the tailnet with a tag, and Tailscale's default SSH rule doesn't cover tagged devices. In Tailscale's admin
console, open **Access controls** and add these entries to the lists there. Use your own login, and the tag shown under
the VM on the **Machines** page:

```json
{
  "grants": [
    { "src": ["you@example.com"], "dst": ["tag:agent-runner"], "ip": ["tcp:22"] }
  ],
  "ssh": [
    { "action": "accept", "src": ["you@example.com"], "dst": ["tag:agent-runner"], "users": ["agent"] }
  ]
}
```

### 2. Open a terminal on the VM

Print the VM's host key fingerprints. Tailscale passes them to your computer apart from the connection you're about to
check. This needs `jq`:

```bash
tailscale status --json |
  jq -r '.Peer[] | select(.HostName == "agent-mable") | .sshHostKeys[]?' |
  ssh-keygen -lf -
```

If it says `command not found`, install that command first. If it only says `is not a public key file`, your computer
doesn't see the VM yet, so check step 1 and the VM's name.
Otherwise connect, and answer `yes` only if the fingerprint it shows is one of them:

```bash
ssh agent@agent-mable
```

Run every command from here on in that terminal.

### 3. Sign in to Claude

```bash
claude auth login
```

Open the link it prints on any device, sign in, and paste the code you get back into the terminal. Use the claude.ai
account you use on your phone and in your browser. Remote Control needs a paid plan, and doesn't work with an API key or
a token from `claude setup-token`.

### 4. Clone a repository

Cloning a public repository needs no login. Cloning a private one does, and so does every push. If `gh auth status`
shows none, set it up first:

1. On GitHub, open **Settings > Developer settings > Personal access tokens > Fine-grained tokens**. Create a token for
   only the repositories you build here, with read and write access to **Contents** and **Pull requests**. Add
   **Workflows** if agents change files in `.github/workflows`.
2. On the VM, run `gh auth login`. Choose **GitHub.com**, **HTTPS**, yes to using it for Git, and
   **Paste an authentication token**.

Then clone, with the repository's owner and name in place of `my-owner` and `my-repo`:

```bash
cd ~/repos
git clone https://github.com/my-owner/my-repo
cd my-repo
mise trust
mise install
```

The last two install the tools that the repository's `mise.toml` lists.

### 5. Trust the repository

Start Remote Control by hand once, because it asks questions that the service can't answer:

```bash
cd ~/repos/my-repo
claude remote-control --name "agent-mable my-repo" --spawn worktree
```

It asks whether to trust the folder. Type `y`, or move to yes if it shows a menu, because Enter alone can mean no. The
first time on this VM, it also asks `Enable Remote Control? (y/n)`. Answer `y`.

When it shows a claude.ai address, press Ctrl+C. The service takes over from here.

### 6. Start the service

```bash
systemctl --user enable --now claude-remote-control@my-repo
sleep 10
systemctl --user status claude-remote-control@my-repo
```

The status should say `active (running)`. If it says `activating (auto-restart)`, a sign-in or an answer from step 5 is
missing, and the last lines of the output say which.

The service starts again after a crash or a reboot, with nobody logged in, so you can close the terminal.

Repeat steps 4 to 6 for each repository. Each one gets its own service.

## Start and steer work

| From | Start a session on the VM | Open and steer one |
| --- | --- | --- |
| A browser | At [claude.ai/code](https://claude.ai/code), open the environment selector and pick the VM under **Remote Control** or **Other machines**. To change the repository, click the folder beside the selector | Pick it in the session list |
| Your phone | In the Claude app's **Code** tab, tap the VM under **Devices** and choose the folder | Pick it in the session list |
| A Claude project | Ask for the task to run in `my-repo` on `agent-mable`, and allow the folder if Claude asks. It then works there without asking about each command | Write in its thread |
| Claude Desktop | Not described in Claude's docs. Use the browser or the phone, or a session [over SSH](#claude-desktop-over-ssh) | Pick it in the session list |

The service opens one session per repository by itself, named `agent-mable my-repo`.

**Check the first one you start.** Ask it to run `hostname`. Then open the `claude-code` project in
[Phoenix](https://phoenix.tailfb3ea.ts.net) from a device on the tailnet. The newest trace should show your prompt and
the output `agent-mable`. If it doesn't, see [When something fails](#when-something-fails).

- **Several at once:** each session you start gets its own Git worktree, so they don't edit each other's files. The
  session the service opened works in `~/repos/my-repo` itself.
- **What a new one starts from:** the default branch as last fetched, which can be a day old. If you have just merged
  something, ask it to fetch and rebase first. Uncommitted files aren't there. Ignored ones such as `.env` come along only if the
  repository lists them in `.worktreeinclude`.
- **Limit:** a repository's service holds five sessions, which may include the one it opened. Archive the ones you're
  done with.
- **Heavy builds:** ask for `build-slot mise run ci`, so that full builds from several sessions take turns.
- **Questions while you're away:** a session that needs a decision waits for you. To hear about it on your phone, allow
  the Claude app's notifications there. Then run `claude` in `~/repos/my-repo` on the VM, type `/config` and turn on
  **Push when actions required**.
- **Dev servers:** to open the VM's port 3000 on your computer, run `ssh -N -L 3000:localhost:3000 agent@agent-mable`
  there, then open `http://localhost:3000`.

## Keep it running

- **Sign-in:** sessions disconnect when the VM's Claude sign-in ends, and using it doesn't extend it. In the output of
  `claude auth status --text`, `Sign-in ends` shows two dates. Run `claude auth login` again before the earlier one.
- **After a restart:** the service brings back the sessions it was serving if it was down for less than about four
  hours. Work that was running stops, so send the session a message to carry on.
- **Updates:** nothing updates Claude Code on the VM yet.
  [Issue #174](https://github.com/basher83/Virgo-Core/issues/174) tracks it.
- **Taking access away:** the VM can act as you in Claude and on GitHub. To end that, run
  `systemctl --user disable --now claude-remote-control@my-repo` for each repository, then `claude auth logout`, and
  revoke the token on GitHub.
- **If you don't trust the VM any more:** don't rely on commands you run there. Shut it down in Proxmox, revoke the
  token on GitHub, and use **Log out of all devices** in your
  [claude.ai account settings](https://claude.ai/settings/account).

## When something fails

Run these in a terminal on the VM. If you can't open one, start with the first two rows.

| What you see | What to do |
| --- | --- |
| `ssh` finds no host or gets no answer | Check in Proxmox that the VM is running, and that Tailscale is connected on your computer. Then `tailscale ping agent-mable` there should print `pong` |
| `ssh` refuses the login | Compare the policy with [step 1](#1-allow-the-login-in-tailscale): your login, the VM's tag and the user `agent` |
| The VM isn't listed, or a session says **Can't reach** or **Remote Control disconnected** | `systemctl --user status claude-remote-control@my-repo`, then `journalctl --user -u claude-remote-control@my-repo -n 50` for the reason |
| `Workspace not trusted` | Do [step 5](#5-trust-the-repository) in that repository, then `systemctl --user restart claude-remote-control@my-repo` |
| `You must be logged in to use Remote Control`, or the login expired | `claude auth login`, then restart the service |
| A session stopped answering, but the service runs | Send it a message. The service starts a crashed session again |
| A connector asks you to sign in | `claude mcp login "claude.ai Slack" --no-browser` with the connector's name. Open the link on your own device, then start a new session |
| `git push` fails | `gh auth status`, then [step 4](#4-clone-a-repository) |
| Nothing new in Phoenix | `~/.arize/harness/install.sh status` should say `registered` and `on` for each agent. Errors are in `~/.arize/harness/logs/` |

For any other message, search
[Remote Control's troubleshooting](https://code.claude.com/docs/en/remote-control#troubleshooting) for its text.

## Claude Desktop over SSH

Claude Desktop can also run a session on the VM through your own SSH connection. Choose it for work you stay with, when
you want Desktop's diff and file panes. Leave long tasks to Remote Control: an SSH session runs on a sign-in that
Desktop lends it, which can end about six hours after Desktop disconnects.

1. Do steps 1, 2 and 4 of the setup.
2. In Desktop's **Code** tab, open the environment selector and choose **Add SSH connection**. It may be under
   **Other machines**.
3. Enter `agent@agent-mable` as the **SSH host**, select **Test connection**, then **Add SSH connection**. If it shows a
   fingerprint, compare it as in step 2 of the setup.
4. Choose the repository's folder in `~/repos` and trust it. Turn on **Worktree** if another session works there.

Claude's guide to [SSH sessions](https://code.claude.com/docs/en/desktop-ssh) has the rest.
