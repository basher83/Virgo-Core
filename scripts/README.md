# Utility Scripts

Standalone helper scripts for this repository. No `mise` task or CI job calls them.

## Available Scripts

### validator.py

Scores Ansible roles for idempotency, security, module selection, error handling, structure and linting. The linting
score needs `ansible-lint` on the `PATH`, and a role's path has to be absolute.

```bash
# Score one role
./scripts/validator.py --role "$PWD/ansible/roles/proxmox_access"

# Score every role, as JSON
./scripts/validator.py --all-roles --output json

# List every option
./scripts/validator.py --help
```

It exits with 1 when a role misses any threshold. The weights and thresholds are at the top of
[validator.py](validator.py).

## Running Scripts

Each script declares its Python version and dependencies in its header, and `uv` installs them on the first run. `uv` is
managed by mise; see [.mise.toml](../.mise.toml).

## Workspace Setup

The root-level `conductor-setup.sh` script initializes the development environment:

- Installs Python dependencies via uv
- Configures Ansible Galaxy collections
- Sets up git hooks (pre-commit, Infisical)
- Copies mise local configuration

Run after cloning the repository:

```bash
./conductor-setup.sh
```

See the root [README.md](../README.md) for complete setup instructions.

## Adding New Scripts

1. **Use uv shebang**: `#!/usr/bin/env -S uv run --script`
2. **Inline dependencies**: Define dependencies in script header
3. **Make executable**: `chmod +x scripts/new-script.py`
4. **Update this README**: Add script to the Available Scripts section

Example Python script header:

```python
#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.13"
# dependencies = [
#   "pyyaml>=6.0",
# ]
# ///
```
