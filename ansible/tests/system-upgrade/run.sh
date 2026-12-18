#!/usr/bin/env bash
# Exercises the CEPH gates in playbooks/system-upgrade.yml on the control
# node, with a stub `ceph` that logs its arguments. No host is contacted and
# nothing is upgraded or rebooted: every scenario that starts before apt runs
# in --check, become is off, and the reboot scenarios start inside the reboot
# block.
# Usage (from ansible/): tests/system-upgrade/run.sh
set -uo pipefail
cd "$(dirname "$0")/../.." || exit 1
work=$(mktemp -d) || exit 1
trap 'rm -rf "$work"' EXIT
mkdir "$work/bin"
cat >"$work/bin/ceph" <<'STUB'
#!/bin/sh
echo "$*" >> "$CEPH_LOG"
case "$1" in
  status)
    [ -n "$CEPH_STATUS" ] && echo "$CEPH_STATUS"
    [ "${CEPH_RC:-0}" != 0 ] && echo "error connecting to the cluster" >&2
    exit "${CEPH_RC:-0}" ;;
  health) echo "HEALTH_OK" ;;
esac
STUB
chmod +x "$work/bin/ceph"
cat >"$work/inventory.yml" <<'INV'
matrix_cluster:
  vars:
    ansible_connection: local
    ansible_become: false
    ansible_python_interpreter: "{{ ansible_playbook_python }}"
  hosts:
    node-a:
    node-b:
INV

# status <health> <osds up> <osds total> <pgs active+clean> <pgs total> [osd_up_since] [osds in] [other state]
# Prints `ceph status -f json` in the shape Squid returns. OSDs in defaults to
# the total (noout keeps a rebooting node's OSDs in). The PGs not in plain
# active+clean are in [other state], by default active+undersized+degraded.
status() {
  local other=$(($5 - $4))
  printf '{"health":{"status":"%s","checks":{"AUTH_INSECURE_CLIENT_KEY_TYPE":{}}},' "$1"
  printf '"osdmap":{"num_osds":%d,"num_up_osds":%d,"num_in_osds":%d,"osd_up_since":%d},' "$3" "$2" "${7:-$3}" "${6:-200}"
  printf '"pgmap":{"num_pgs":%d,"pgs_by_state":[{"state_name":"active+clean","count":%d}' "$5" "$4"
  [ "$other" -gt 0 ] && printf ',{"state_name":"%s","count":%d}' "${8:-active+undersized+degraded}" "$other"
  printf ']}}\n'
}
clean_warn=$(status HEALTH_WARN 12 12 97 97)
node_down_warn=$(status HEALTH_WARN 8 12 0 97)
in_block='{"auto_reboot": true, "ceph_recovery_timeout": 20, "ceph_osd_up_since_pre": 100, "reboot_required": {"stat": {"exists": true}}}'
failures=0

# scenario <name> <ceph status stdout> <ceph status rc> <expected ceph calls> <expected text> [ansible args...]
# A trailing * in the expected calls matches any further calls.
scenario() {
  local name=$1 status_out=$2 rc=$3 want_calls=$4 want_text=$5
  shift 5
  : >"$work/ceph.log"
  PATH="$work/bin:$PATH" CEPH_LOG="$work/ceph.log" CEPH_STATUS="$status_out" CEPH_RC=$rc \
    uv run ansible-playbook -i "$work/inventory.yml" --limit node-a playbooks/system-upgrade.yml "$@" >"$work/out" 2>&1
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

scenario "HEALTH_ERR stops before apt" "$(status HEALTH_ERR 12 12 97 97)" 0 \
  "status -f json" "Resolve it before running" -e auto_reboot=true --check
scenario "unreadable status stops before apt" "" 1 \
  "status -f json" "error connecting to the cluster" -e auto_reboot=true --check
scenario "non-zero ceph exit stops before apt" "$clean_warn" 1 \
  "status -f json" "rc=1" -e auto_reboot=true --check
scenario "clean HEALTH_WARN passes the gate" "$clean_warn" 0 \
  "status -f json*" "TASK [Update APT cache]" --check
scenario "HEALTH_WARN with OSDs down stops before apt" "$node_down_warn" 0 \
  "status -f json" "OSDs 8/12 up, 12/12 in; PGs 0/97 active+clean" -e auto_reboot=true --check
scenario "PGs not all clean stops before apt" "$(status HEALTH_WARN 12 12 96 97)" 0 \
  "status -f json" "12/12 in; PGs 96/97 active+clean" -e auto_reboot=true --check
# Remapped PGs are clean on a temporary acting set but still moving data.
scenario "active+clean+remapped stops before apt" "$(status HEALTH_WARN 12 12 96 97 200 12 active+clean+remapped)" 0 \
  "status -f json" "12/12 in; PGs 96/97 active+clean" -e auto_reboot=true --check
# A routine deep scrub does not block the upgrade.
scenario "active+clean+scrubbing+deep passes the gate" "$(status HEALTH_WARN 12 12 96 97 200 12 active+clean+scrubbing+deep)" 0 \
  "status -f json*" "PGs 97/97 active+clean" --check
scenario "OSD out stops before apt" "$(status HEALTH_WARN 12 12 97 97 200 11)" 0 \
  "status -f json" "OSDs 12/12 up, 11/12 in" -e auto_reboot=true --check
# The baseline for osd_up_since is read inside the reboot block, before noout.
# The reboot then fails: Ansible refuses to reboot over a local connection.
scenario "baseline is read before noout" "$clean_warn" 0 \
  "status -f json|osd set noout|osd unset noout" "changed: [node-a -> node-b]" \
  -e "{\"auto_reboot\": true, \"reboot_required\": {\"stat\": {\"exists\": true}}}" \
  --start-at-task "Read CEPH status before reboot"
scenario "failed reboot unsets noout" "$clean_warn" 0 \
  "osd set noout|osd unset noout" "changed: [node-a -> node-b]" \
  -e "$in_block" --start-at-task "Set CEPH noout flag before reboot"
scenario "recovery wait passes once OSDs up and PGs clean" "$clean_warn" 0 \
  "status -f json|osd unset noout|health" "ok: [node-a -> node-b]" \
  -e "$in_block" --start-at-task "Wait for CEPH OSDs up and PGs active+clean"
# The #109 case: HEALTH_WARN with the node's OSDs still down. The wait must not
# pass on the health string. The timeout comes in as a -e string here.
scenario "recovery wait holds on HEALTH_WARN with OSDs down" "$node_down_warn" 0 \
  "status -f json|status -f json|status -f json|osd unset noout" "changed: [node-a -> node-b]" \
  -e "$in_block" -e ceph_recovery_timeout=20 --start-at-task "Wait for CEPH OSDs up and PGs active+clean"
# All OSDs read up and PGs clean, but osd_up_since predates the reboot: the
# node's OSDs were not yet marked down, so the wait must not pass.
scenario "recovery wait holds on stale all-up status" "$(status HEALTH_WARN 12 12 97 97 100)" 0 \
  "status -f json|status -f json|status -f json|osd unset noout" "changed: [node-a -> node-b]" \
  -e "$in_block" --start-at-task "Wait for CEPH OSDs up and PGs active+clean"
# Check mode skips the reboot, so osd_up_since does not move (100 = baseline).
scenario "recovery wait passes in check mode without a restart" "$(status HEALTH_WARN 12 12 97 97 100)" 0 \
  "status -f json|health" "ok: [node-a -> node-b]" \
  -e "$in_block" --check --start-at-task "Wait for CEPH OSDs up and PGs active+clean"

exit "$failures"
