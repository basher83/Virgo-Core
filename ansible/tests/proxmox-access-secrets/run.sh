#!/usr/bin/env bash
# Exercises token creation and the Terraform env export in roles/proxmox_access
# on the control node, with a stub `pveum` that hands out a made-up token. No
# host is contacted. The run's output is printed, then checked: the token must
# reach the exported file, and must not reach the output, even with --diff.
# ANSIBLE_NO_LOG is off so that a setting in the shell can't hide a leak.
# Usage (from ansible/): tests/proxmox-access-secrets/run.sh
set -uo pipefail
cd "$(dirname "$0")/../.." || exit 1
work=$(mktemp -d) || exit 1
trap 'rm -rf "$work"' EXIT
token=made-up-token-0000-1111-2222
mkdir "$work/bin" || exit 1
cat >"$work/bin/pveum" <<STUB
#!/bin/sh
case "\$*" in
  *"token add"*) echo "$token" ;;
esac
STUB
chmod +x "$work/bin/pveum" || exit 1
cat >"$work/playbook.yml" <<PLAY
- name: Create a token and export it
  hosts: localhost
  connection: local
  vars:
    ansible_become: false
    ansible_python_interpreter: "{{ ansible_playbook_python }}"
    proxmox_api_host: localhost
    proxmox_tokens: [{userid: terraform@pam, tokenid: automation}]
    terraform_env_dir: "$work/env"
  tasks:
    - ansible.builtin.include_role: {name: proxmox_access, tasks_from: tokens.yml}
    - ansible.builtin.include_role: {name: proxmox_access, tasks_from: env_export.yml}
PLAY

PATH="$work/bin:$PATH" ANSIBLE_CACHE_PLUGIN=memory ANSIBLE_NO_LOG=false \
  uv run ansible-playbook -i localhost, "$work/playbook.yml" --diff 2>&1 | tee "$work/out"
play=$?

failures=0
# The directory task before the export prints a diff, which shows that diffs were on
if [ "$play" -eq 0 ] && grep -qF "+++ after" "$work/out"; then
  echo "PASS the play finishes and prints diffs"
else
  echo "FAIL the play finishes and prints diffs"
  failures=1
fi
if grep -rqF "$token" "$work/env"; then
  echo "PASS the token reaches the exported file"
else
  echo "FAIL the token reaches the exported file"
  failures=$((failures + 1))
fi
if grep -qF "$token" "$work/out"; then
  echo "FAIL the token stays out of the output"
  failures=$((failures + 1))
else
  echo "PASS the token stays out of the output"
fi
exit "$failures"
