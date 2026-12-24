#!/usr/bin/env bash
# One end of steam_relay_spike.gd, from a DIR made by "prepare.sh DIR steam-server".
# Writes DIR/NAME.json and DIR/NAME.log.
# Usage: run_relay.sh DIR NAME ARGUMENT...
set -uo pipefail
dir=$1 name=$2
shift 2
HOME="$dir/steam-home" SteamAppId=480 "$dir/godot" --headless --path "$dir/project" \
  -s res://tools/m1_0_spike/steam_relay_spike.gd -- out="$dir/$name.json" id_file="$dir/host_id" "$@" \
  >"$dir/$name.log" 2>&1
code=$?
cat "$dir/$name.json"
exit "$code"
