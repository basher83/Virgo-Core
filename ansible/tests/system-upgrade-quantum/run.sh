#!/usr/bin/env bash
# Exercises the quorum gates in playbooks/system-upgrade-quantum.yml on the
# control node, with a stub `pvesh`. No host is contacted and nothing is
# upgraded or rebooted: scenarios run in --check or start inside the reboot
# block, and become is off. Scenarios are independent and run in parallel.
# Usage (from ansible/): tests/system-upgrade-quantum/run.sh
set -uo pipefail
cd "$(dirname "$0")/../.." || exit 1
work=$(mktemp -d) || exit 1
trap 'rm -rf "$work"' EXIT
mkdir "$work/bin"
cat >"$work/bin/pvesh" <<'STUB'
#!/bin/sh
echo "$*" >> "$PVESH_LOG"
[ "${PVESH_RC:-0}" != 0 ] && echo "ipcc_send_rec failed" >&2
echo "$PVESH_OUT"
exit "${PVESH_RC:-0}"
STUB
printf '#!/bin/sh\necho 1.0.0\n' >"$work/bin/tailscale"
cat >"$work/bin/uname" <<'STUB'
#!/bin/sh
[ "$*" = "-r" ] && [ -n "$RUNNING_KERNEL" ] && echo "$RUNNING_KERNEL" && exit 0
exec /usr/bin/uname "$@"
STUB
chmod +x "$work/bin/pvesh" "$work/bin/tailscale" "$work/bin/uname" || exit 1
cat >"$work/inventory.yml" <<'INV'
quantum_cluster:
  vars:
    ansible_connection: local
    ansible_become: false
    ansible_python_interpreter: "{{ ansible_playbook_python }}"
  hosts:
    holly:
    lloyd:
    mable:
INV

# status <quorate 0|1> <online holly> <online lloyd> <online mable>
# The shape `pvesh get /cluster/status` returned on holly (PVE 9.2).
status() {
  printf '[{"type":"cluster","id":"cluster","name":"doggos","nodes":3,"quorate":%d},' "$1"
  printf '{"type":"node","name":"holly","online":%d},' "$2"
  printf '{"type":"node","name":"lloyd","online":%d},' "$3"
  printf '{"type":"node","name":"mable","online":%d}]' "$4"
}
healthy=$(status 1 1 1 1)

# scenario <id> <name> <pvesh stdout> <pvesh rc> <pvesh calls> <expected text> <forbidden text> [ansible args...]
scenario() {
  local id=$1 name=$2 out=$3 rc=$4 want_calls=$5 want=$6 forbid=$7 calls
  shift 7
  : >"$work/$id.log"
  PATH="$work/bin:$PATH" RUNNING_KERNEL="${RUNNING_KERNEL:-}" PVESH_LOG="$work/$id.log" PVESH_OUT="$out" PVESH_RC=$rc \
    ANSIBLE_CACHE_PLUGIN=memory \
    uv run ansible-playbook -i "$work/inventory.yml" \
    playbooks/system-upgrade-quantum.yml "$@" >"$work/$id.out" 2>&1
  calls=$(wc -l <"$work/$id.log" | tr -d ' ')
  if [ "$calls" = "$want_calls" ] && grep -qF "$want" "$work/$id.out" &&
    ! grep -qF "$forbid" "$work/$id.out"; then
    echo "PASS $name"
  else
    echo "FAIL $name: $calls pvesh calls, want $want_calls; want '$want', forbid '$forbid'"
    tail -25 "$work/$id.out"
    return 1
  fi
}

apt_task="TASK [Update APT cache]"
source_task="TASK [Enable the Tailscale APT repository]"
wait_task="Wait for quorum with every node online"
reboot_vars='{"auto_reboot": true, "quorum_recovery_timeout": 20, "reboot_required": {"stat": {"exists": true}}, "newest_kernel": {"stdout": "x"}}'
kernel_vars='{"reboot_required": {"stat": {"exists": false}}, "newest_kernel": {"stdout": "99.0.0-1-pve"}}'

pids=()
scenario gate-ok "healthy cluster passes the gate" "$healthy" 0 1 \
  "$source_task" "Cluster is not healthy" --check --limit mable &
pids+=($!)
scenario no-quorum "no quorum stops before any change" "$(status 0 1 1 1)" 0 1 \
  "quorate=False, 3/3 nodes online" "$source_task" --check --limit mable &
pids+=($!)
# Also proves serial: a failed first node stops the rest, and mable is first.
scenario node-down "an offline node stops the whole run at mable" "$(status 1 1 0 1)" 0 1 \
  "fatal: [mable]" "$apt_task" --check &
pids+=($!)
scenario unreadable "a failing pvesh stops before any change" "" 1 1 \
  "ipcc_send_rec failed" "$source_task" --check --limit mable &
pids+=($!)
scenario wait-ok "the wait passes once every node is online" "$healthy" 0 1 \
  "done, Tailscale 1.0.0" "fatal:" -e "$reboot_vars" --limit mable --start-at-task "$wait_task" &
pids+=($!)
# 2 retries: the first attempt plus two more, then failure.
scenario wait-holds "the wait holds while a node is offline" "$(status 1 1 1 0)" 0 3 \
  "fatal: [mable]" "done, Tailscale" -e "$reboot_vars" --limit mable --start-at-task "$wait_task" &
pids+=($!)
# Both start at the live kernel read, with a stub `uname -r`. The gathered kernel
# fact is this machine's own, so it never matches: a cached fact after a reboot
# is stale in the same way.
RUNNING_KERNEL=98.0.0-1-pve scenario kernel "a newer installed kernel means a reboot is required" "$healthy" 0 0 \
  "mable: REBOOT REQUIRED (running 98.0.0-1-pve" "TASK [Reboot the node]" -e "$kernel_vars" --check --limit mable \
  --start-at-task "Read the running kernel" &
pids+=($!)
RUNNING_KERNEL=99.0.0-1-pve scenario stale-fact "a stale kernel fact does not ask for a reboot" "$healthy" 0 0 \
  "mable: No reboot needed (running 99.0.0-1-pve" "REBOOT REQUIRED" -e "$kernel_vars" --check --limit mable \
  --start-at-task "Read the running kernel" &
pids+=($!)

failures=0
for pid in "${pids[@]}"; do wait "$pid" || failures=$((failures + 1)); done
exit "$failures"
