#!/usr/bin/env bash
# Exercises the checks that stop create-agent-vm.yml when the VM couldn't send
# traces, on the control node, with stub `pvesh` and `tailscale` commands and a
# stand-in for Phoenix. The role runs in its real order, but every task file
# that would change the machine is replaced by a message. No host is contacted.
# Usage (from ansible/): tests/agent-vm-tracing/run.sh
set -uo pipefail
cd "$(dirname "$0")/../.." || exit 1
work=$(mktemp -d) || exit 1
phoenix=
trap 'kill "$phoenix" 2>/dev/null; rm -rf "$work"' EXIT
mkdir "$work/bin" || exit 1
cat >"$work/bin/tailscale" <<'STUB'
#!/bin/sh
printf '{"BackendState": "%s"}\n' "$TAILNET_STATE"
STUB
cat >"$work/bin/pvesh" <<'STUB'
#!/bin/sh
echo "$GUESTS"
STUB
chmod +x "$work/bin/tailscale" "$work/bin/pvesh" || exit 1
cat >"$work/phoenix.py" <<'PY'
import http.server
import pathlib
import sys


class Phoenix(http.server.BaseHTTPRequestHandler):
    def do_POST(self):
        size = int(self.headers.get("Content-Length") or 0)
        with open(sys.argv[2], "a") as log:
            log.write(f"{self.path} {self.headers['Content-Type']} {size} bytes\n")
        self.send_response(200)
        self.end_headers()

    def log_message(self, *args):
        pass


server = http.server.HTTPServer(("127.0.0.1", 0), Phoenix)
pathlib.Path(sys.argv[1]).write_text(str(server.server_port))
server.serve_forever()
PY
python3 "$work/phoenix.py" "$work/port" "$work/received" &
phoenix=$!
for _ in $(seq 50); do
  [ -s "$work/port" ] && break
  sleep 0.1
done
up="http://127.0.0.1:$(cat "$work/port")" || exit 1
down=http://127.0.0.1:9
cat >"$work/inventory.yml" <<'INV'
quantum_cluster:
  vars:
    ansible_connection: local
    ansible_become: false
    ansible_python_interpreter: "{{ ansible_playbook_python }}"
  hosts:
    mable:
      node_id: 4
INV
mkdir "$work/roles" && cp -R roles/agent_host "$work/roles/" || exit 1
tasks=$work/roles/agent_host/tasks
for file in user packages tools tailscale github tracing; do
  printf -- '- ansible.builtin.debug: {msg: "ran %s"}\n' "$file" >"$tasks/$file.yml"
done
# The role's own marker of a finished run would land on this machine
sed "s|/var/lib/agent-host-configured|$work/configured|" roles/agent_host/tasks/main.yml >"$tasks/main.yml"
cat >"$work/guest.yml" <<'PLAY'
- name: Run the role
  hosts: mable
  gather_facts: false
  roles: [agent_host]
PLAY
vm=playbooks/create-agent-vm.yml
existing='[{"vmid": 1104, "node": "mable"}, {"vmid": 9104, "node": "elsewhere", "name": "taken"}]'

# scenario <id> <name> <key> <expected text> <forbidden text> <playbook> [ansible args...]
scenario() {
  local id=$1 name=$2 key=$3 want=$4 forbid=$5
  shift 5
  PATH="$work/bin:$PATH" TAILNET_STATE="${TAILNET_STATE:-Running}" GUESTS="${GUESTS:-[]}" \
    TAILSCALE_AUTH_KEY=$key ANSIBLE_CACHE_PLUGIN=memory ANSIBLE_RETRY_FILES_ENABLED=false \
    ANSIBLE_ROLES_PATH="$work/roles:roles:$HOME/.ansible/roles" \
    uv run ansible-playbook -i "$work/inventory.yml" "$@" >"$work/$id.out" 2>&1
  if grep -qF "$want" "$work/$id.out" && ! grep -qF "$forbid" "$work/$id.out"; then
    echo "PASS $name"
  else
    echo "FAIL $name: want '$want', forbid '$forbid'"
    tail -25 "$work/$id.out"
    return 1
  fi
}

pids=()
scenario no-address "an empty Phoenix address stops the role before any change" "" \
  "Set agent_host_phoenix_endpoint. Nothing on it was changed." "ran user" \
  "$work/guest.yml" -e agent_host_phoenix_endpoint= &
pids+=($!)
TAILNET_STATE=NeedsLogin scenario no-key "a VM off the tailnet without a key stops before any change" "" \
  "Set TAILSCALE_AUTH_KEY. Nothing on it was changed." "ran user" "$work/guest.yml" &
pids+=($!)
scenario down "a Phoenix that doesn't answer stops the role before any change" "" \
  "This VM can't send traces to $down" "ran user" "$work/guest.yml" -e agent_host_phoenix_endpoint=$down &
pids+=($!)
TAILNET_STATE=NeedsLogin scenario joined-down "a VM that joins and can't reach Phoenix stops before tracing" made-up \
  "This VM can't send traces to $down" "ran tracing" "$work/guest.yml" -e agent_host_phoenix_endpoint=$down &
pids+=($!)
scenario up "a VM on the tailnet that reaches Phoenix is set up" "" \
  "ran tracing" "fatal:" "$work/guest.yml" -e "agent_host_phoenix_endpoint=$up" &
pids+=($!)
TAILNET_STATE=NeedsLogin scenario joined-up "a VM that joins and reaches Phoenix is set up" made-up \
  "ran tracing" "fatal:" "$work/guest.yml" -e "agent_host_phoenix_endpoint=$up" &
pids+=($!)
# The tag skips the Infisical lookup, which these two don't get far enough to use
scenario new-vm "a new VM without a key stops before the VM exists" "" \
  "A new VM needs TAILSCALE_AUTH_KEY" "Look for this node's template" "$vm" --check --skip-tags infisical &
pids+=($!)
# Stopped on purpose at the next check, by a template ID that is taken
GUESTS=$existing scenario old-vm "an existing VM needs no key" "" \
  "ID 9104 is taken on elsewhere" "A new VM needs" "$vm" --check --skip-tags infisical &
pids+=($!)

failures=0
for pid in "${pids[@]}"; do wait "$pid" || failures=$((failures + 1)); done
# One from each of the two runs that could reach it, and neither held a trace
if [ "$(sort "$work/received" | uniq -c | tr -s ' ')" = " 2 /v1/traces application/x-protobuf 0 bytes" ]; then
  echo "PASS Phoenix gets one empty export from each run"
else
  echo "FAIL Phoenix gets one empty export from each run, not: $(cat "$work/received")"
  failures=$((failures + 1))
fi
exit "$failures"
