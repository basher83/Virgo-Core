#!/usr/bin/env bash
# Exercises the CEPH health gates in playbooks/system-upgrade.yml on the
# control node, with a stub `ceph` that logs its arguments. No host is
# contacted and nothing is upgraded or rebooted: every scenario that starts
# before apt runs in --check, become is off, and the reboot scenarios start
# inside the reboot block.
# Usage (from ansible/): tests/system-upgrade/run.sh
set -uo pipefail
cd "$(dirname "$0")/../.." || exit 1
work=$(mktemp -d) || exit 1
trap 'rm -rf "$work"' EXIT
mkdir "$work/bin"
cat > "$work/bin/ceph" <<'STUB'
#!/bin/sh
echo "$*" >> "$CEPH_LOG"
if [ "$1" = health ]; then
  [ -n "$CEPH_HEALTH" ] && echo "$CEPH_HEALTH"
  [ "${CEPH_RC:-0}" != 0 ] && echo "error connecting to the cluster" >&2
  exit "${CEPH_RC:-0}"
fi
STUB
chmod +x "$work/bin/ceph"
cat > "$work/inventory.yml" <<'INV'
matrix_cluster:
  vars:
    ansible_connection: local
    ansible_become: false
    ansible_python_interpreter: "{{ ansible_playbook_python }}"
  hosts:
    node-a:
    node-b:
INV
in_block='{"auto_reboot": true, "ceph_health_timeout": 20, "reboot_required": {"stat": {"exists": true}}}'
failures=0

# scenario <name> <ceph health stdout> <ceph health rc> <expected ceph calls> <expected text> [ansible args...]
# A trailing * in the expected calls matches any further calls.
scenario() {
  local name=$1 health=$2 rc=$3 want_calls=$4 want_text=$5
  shift 5
  : > "$work/ceph.log"
  PATH="$work/bin:$PATH" CEPH_LOG="$work/ceph.log" CEPH_HEALTH="$health" CEPH_RC=$rc \
    uv run ansible-playbook -i "$work/inventory.yml" --limit node-a playbooks/system-upgrade.yml "$@" > "$work/out" 2>&1
  local calls
  calls=$(paste -sd'|' "$work/ceph.log")
  # shellcheck disable=SC2053 # unquoted right side so a trailing * globs
  if [[ $calls == $want_calls ]] && grep -qF "$want_text" "$work/out"; then
    echo "PASS $name (ceph: $calls)"
  else
    echo "FAIL $name: ceph calls '$calls', want '$want_calls'; want text '$want_text'"
    tail -20 "$work/out"
    failures=$((failures + 1))
  fi
}

scenario "HEALTH_ERR stops before apt" "HEALTH_ERR AUTH_INSECURE_SERVICE_KEY_TYPE" 0 \
  "health" "Resolve it before running" -e auto_reboot=true --check
scenario "unreadable health stops before apt" "" 1 \
  "health" "error connecting to the cluster" -e auto_reboot=true --check
scenario "non-zero ceph exit stops before apt" "HEALTH_OK" 1 \
  "health" "rc=1" -e auto_reboot=true --check
scenario "HEALTH_WARN passes the gate" "HEALTH_WARN AUTH_INSECURE_CLIENT_KEY_TYPE" 0 \
  "health*" "TASK [Update APT cache]" --check
scenario "failed reboot unsets noout" "HEALTH_OK" 0 \
  "osd set noout|osd unset noout" "changed: [node-a -> node-b]" \
  -e "$in_block" --start-at-task "Set CEPH noout flag before reboot"
scenario "failed recovery wait unsets noout" "HEALTH_ERR AUTH_INSECURE_SERVICE_KEY_TYPE" 0 \
  "health|health|health|osd unset noout" "changed: [node-a -> node-b]" \
  -e "$in_block" --start-at-task "Wait for CEPH to recover"

exit "$failures"
