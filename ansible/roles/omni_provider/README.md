# omni_provider

Run Omni's Proxmox infrastructure provider on an Ubuntu 24.04 host that has Docker. Used by
[deploy-omni-provider.yml](../../playbooks/deploy-omni-provider.yml), which also creates the LXC container and installs
Docker with `geerlingguy.docker`. Variables are in [defaults/main.yml](defaults/main.yml).

The role deploys `proxmox-provider/compose.yml` from
[Omni-Scale](https://github.com/basher83/Omni-Scale/blob/main/proxmox-provider/compose.yml) at a pinned commit, then
waits to see that the provider stays connected to Omni.

## Secrets

The provider's keys and Proxmox login stay in Infisical. Ansible never reads them, and no `.env` or `config.yaml` is
written. The role installs `omni-provider-compose`, which fetches them and runs `docker compose`. After you change one
in Infisical, load it on the host with:

```bash
/usr/local/bin/omni-provider-compose up -d
```

- **On the host:** one Infisical machine identity, in `/etc/infisical/omni-provider.env`, readable only by root.
- **In Docker:** the values are also in the containers' settings, where `docker inspect` shows them to root. So a
  restart or a reboot doesn't need Infisical.
- **Plain `docker compose up`** stops with an error, because the compose file requires every secret.

## Before the first run

1. In Infisical, create a machine identity with Universal Auth, and give it Viewer on the `omni-scale` project only.
2. Save its client ID and secret in the Homelab project, `/matrix` in prod, as `OMNI_PROVIDER_INFISICAL_CLIENT_ID` and
   `OMNI_PROVIDER_INFISICAL_CLIENT_SECRET`. The playbook reads them from there.
3. Check `TS_AUTHKEY` in `omni-scale`. It is used only when the host has no Tailscale login yet. An auth key lasts 90
   days at most. The secret of an OAuth client with the scope `auth_keys` and the tag `tag:controller` doesn't expire.
   Add `?ephemeral=false&preauthorized=true` to the end of it.

A dry run (`--check`) works only after one real run has finished.
