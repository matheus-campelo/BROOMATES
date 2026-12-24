#!/usr/bin/env bash
# Runs one host and three clients, each in its own network namespace, behind
# Linux netem. No root needed: everything lives in an unprivileged user namespace.
# Usage: run_broom.sh PROJECT GODOT OUT_DIR METHOD ONE_WAY_MS JITTER_MS LOSS_PCT SECONDS [ARGUMENT...]
# Extra arguments go to broom_spike.gd as they are, such as speech=FILE.
set -euo pipefail
if [ "${SPIKE_INNER:-}" != 1 ]; then
  # The PID namespace takes every process down with the script, however it ends.
  SPIKE_INNER=1 exec unshare -Urnm --pid --fork --mount-proc --kill-child bash "$0" "$@"
fi
project=$1 godot=$2 out=$(realpath -m "$3") method=$4 delay=$5 jitter=$6 loss=$7 seconds=$8
mkdir -p "$out"
scene=res://tools/m1_0_spike/broom_spike.tscn
common=(--headless --path "$project" "$scene" -- "method=$method" "seconds=$seconds" "ip=10.77.0.1" "${@:9}")
netem="delay ${delay}ms ${jitter}ms loss ${loss}%"

ip link set lo up
ip link add br0 type bridge
ip addr add 10.77.0.1/24 dev br0
ip link set br0 up
# Output hook: whole IP packets the host sends, counted before netem drops any.
nft add table inet host
nft 'add chain inet host out { type filter hook output priority 0; }'
nft 'add rule inet host out ip daddr 10.77.0.0/24 udp sport 7777 counter'

pids=()
for n in 1 2 3; do
  unshare -n sleep 600 &
  holder=$!
  until [ "$(readlink /proc/$holder/ns/net)" != "$(readlink /proc/self/ns/net)" ]; do :; done
  ip link add "v$n" type veth peer name eth0 netns "$holder"
  ip link set "v$n" master br0 up
  nsenter -t "$holder" -n sh -c "ip addr add 10.77.0.1$n/24 dev eth0 && ip link set eth0 up"
  tc qdisc add dev "v$n" root netem $netem
  nsenter -t "$holder" -n tc qdisc add dev eth0 root netem $netem
  nsenter -t "$holder" -n "$godot" "${common[@]}" role=client "out=$out/client$n.csv" >"$out/client$n.log" 2>&1 &
  pids+=($!)
done
(while sleep 0.5; do
  echo "$(date +%s.%N) $(nft list chain inet host out | grep -oP 'packets \d+ bytes \d+')"
done >"$out/host_bytes.txt") &
"$godot" "${common[@]}" role=host "out=$out/host.csv" >"$out/host.log" 2>&1
wait "${pids[@]}"
