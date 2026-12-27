#!/usr/bin/env bash
# Usage: GODOT=<the pinned Godot> tests/run_suites.sh [<part> <parts>]
# Runs the suites listed here, the only list of them, one after another, in a project
# that was already imported. With "<part> <parts>", such as "0 4", runs only that share.
#
# CI runs every part at once, each on a computer of its own. The suites play in real
# time with up to four games each: side by side on one computer they would take each
# other's processor, ports, player numbers (LocalIdentity) and files in user://.
set -uo pipefail
cd "$(dirname "$0")/.."

part="${1:-0}"
parts="${2:-1}"
if [ -z "${GODOT:-}" ] || [ "$part" -ge "$parts" ]; then
  echo "Usage: GODOT=<the pinned Godot> tests/run_suites.sh [<part> <parts>], parts from 0" >&2
  exit 2
fi
# Below the limit of the CI step, so that a suite that hangs is still named.
limit=10m
logs=builds/suites

# <script>|<line that only a finished, green run prints>
# The parts take turns down the list, so a new suite at the end needs nothing else.
green="[1-9][0-9]* passed, 0 failed"
suites=(
  "tests/run_tests.gd|^SUMMARY: $green"
  "tests/anim_arm_check.gd|^SUMMARY: $green"
  "tests/anim_breath_check.gd|^SUMMARY: $green"
  "tests/anim_secondary_check.gd|^SUMMARY: $green"
  "tests/anim_correcoes_check.gd|^CORRECOES SUMMARY: $green"
  "tests/controls_camera_check.gd|^CONTROLS SUMMARY: $green"
  "tests/carry_anchor_check.gd|^CARRY_ANCHOR: PASS"
  "tests/broom_feel_check.gd|^SUMMARY: $green"
  "tests/p2_verbs_seat_check.gd|^P2_VERBS_SEAT: PASS"
  "scenes/audio/audio_sfx_check.gd|^SUMMARY: $green"
  "scenes/vfx/vfx_headless_check.gd|^VFX SUMMARY: $green"
  # Only static budgets: the time of a frame is printed to compare, never judged,
  # because a shared runner does not measure it steadily (CONTRACTS 11).
  "tests/perf_check.gd|^PERF SUMMARY static_budget_failures=0$"
  "tests/juice_integration_check.gd|^JUICE SUMMARY: $green"
  "tests/comic_failure_objective_check.gd|^SUMMARY: $green"
  "tests/onda3_cargo_check.gd|^ONDA3_CARGO: PASS"
  "tests/onda3_p2_verbs_check.gd|^ONDA3_P2_VERBS: PASS"
  "tests/network_manager_check.gd|^NETWORK SUMMARY: $green"
  "tests/rejoin_check.gd|^REJOIN SUMMARY: $green"
  "tests/save_check.gd|^SAVE SUMMARY: $green"
  "tests/menu_lobby_check.gd|^MENU SUMMARY: $green"
  "tests/snapshot_buffer_check.gd|^SNAPSHOT BUFFER SUMMARY: $green"
  "tests/player_sync_check.gd|^PLAYER SYNC SUMMARY: $green"
  "tests/broom_rules_check.gd|^BROOM RULES SUMMARY: $green"
  "tests/input_states_check.gd|^INPUT STATES SUMMARY: $green"
  "tests/broom_sync_check.gd|^BROOM SYNC SUMMARY: $green"
  "tests/broom_pulls_check.gd|^BROOM PULLS SUMMARY: $green"
  "tests/flight_modes_check.gd|^FLIGHT MODES SUMMARY: $green"
  "tests/broom_crew_check.gd|^BROOM CREW SUMMARY: $green"
  "tests/training_check.gd|^TRAINING SUMMARY: $green"
  "tests/grimoire_check.gd|^GRIMOIRE SUMMARY: $green"
  "tests/winch_rules_check.gd|^WINCH RULES SUMMARY: $green"
  "tests/winch_sync_check.gd|^WINCH SYNC SUMMARY: $green"
  "tests/crate_sync_check.gd|^CRATE SYNC SUMMARY: $green"
  "tests/rescue_sync_check.gd|^RESCUE SYNC SUMMARY: $green"
  "tests/expedition_check.gd|^EXPEDITION SUMMARY: $green"
  "tests/night_sale_check.gd|^NIGHT SALE SUMMARY: $green"
  "tests/signals_check.gd|^SIGNALS SUMMARY: $green"
  "tests/spells_check.gd|^SPELLS SUMMARY: $green"
  "tests/voice_check.gd|^VOICE SUMMARY: $green"
  "tests/voice_echo_check.gd|^VOICE ECHO SUMMARY: $green"
  "tests/lobby_voice_check.gd|^LOBBY VOICE SUMMARY: $green"
  "tests/close_check.gd|^CLOSE SUMMARY: $green"
  "tests/steam_invite_check.gd|^INVITE SUMMARY: $green"
  "tests/steam_guests_check.gd|^GUESTS SUMMARY: $green"
  "tests/steam_route_log_check.gd|^STEAM LOG SUMMARY: $green"
  "tests/m0_loop_simulation.gd|^LOOP SUMMARY: $green"
  "tests/hub_terminals_check.gd|^HUB TERMINALS SUMMARY: $green"
  "tests/dual_use_check.gd|^DUAL USE SUMMARY: $green"
  "tests/local_training_check.gd|^LOCAL TRAINING SUMMARY: $green"
  "tests/world_wire_check.gd|^WORLD WIRE SUMMARY: $green"
  "tests/magnet_check.gd|^MAGNET SUMMARY: $green"
  "tests/hat_steady_check.gd|^HAT STEADY SUMMARY: $green"
  "tests/broom_throttle_check.gd|^BROOM THROTTLE SUMMARY: $green"
  "tests/anim_wobble_check.gd|^WOBBLE SUMMARY: $green"
  "tests/anim_lean_check.gd|^LEAN SUMMARY: $green"
  "tests/traps_check.gd|^TRAPS SUMMARY: $green"
  "tests/puzzles_check.gd|^PUZZLES SUMMARY: $green"
  "tests/noise_check.gd|^NOISE SUMMARY: $green"
  "tests/enemy_sync_check.gd|^ENEMY SYNC SUMMARY: $green"
  "tests/pigeon_check.gd|^PIGEON SUMMARY: $green"
  "tests/inspector_check.gd|^INSPECTOR SUMMARY: $green"
  "tests/night_enemies_check.gd|^NIGHT ENEMIES SUMMARY: $green"
  "tests/mannequin_check.gd|^MANNEQUIN SUMMARY: $green"
  "tests/rift_shadow_check.gd|^RIFT SHADOW SUMMARY: $green"
  "tests/route_effects_check.gd|^ROUTE EFFECTS SUMMARY: $green"
  "tests/crossing_check.gd|^CROSSING SUMMARY: $green"
  "tests/gale_check.gd|^GALE SUMMARY: $green"
  "tests/next_session_check.gd|^NEXT SESSION SUMMARY: $green"
  "tests/economy_log_check.gd|^ECONOMY LOG SUMMARY: $green"
  "tests/daily_expedition_check.gd|^DAILY EXPEDITION SUMMARY: $green"
  "tests/radio_check.gd|^RADIO SUMMARY: $green"
)

# A suite is green only if it ends well, prints no error of its own and prints its line.
# Nothing is run again: a retry would hide a real flake.
run_suite() { # <script> <green line>; leaves in `problem` what went wrong
  local log="$logs/$(basename "$1" .gd).log"
  timeout "$limit" "$GODOT" --headless --path . --script "res://$1" 2>&1 | tee "$log"
  local code="${PIPESTATUS[0]}"
  problem=""
  if [ "$code" -eq 124 ]; then
    problem+=", still running after $limit"
  elif [ "$code" -ne 0 ]; then
    problem+=", exit code $code"
  fi
  if grep -qE "^(SCRIPT ERROR:|FAIL:|ERROR: FAIL:)|PERF verdict FAIL" "$log"; then
    problem+=", failures or script errors"
  fi
  # Scripts that name each other can keep every resource they use.
  if grep -qE "^ERROR: .*(still in use|leaked) at exit" "$log"; then
    problem+=", resources still in use at exit"
  fi
  if ! grep -qE "$2" "$log"; then
    problem+=", no green summary line"
  fi
  problem="${problem#, }"
}

mkdir -p "$logs"
table=("| Suite | Seconds | Result |" "| --- | --- | --- |")
failed=0
for ((index = part; index < ${#suites[@]}; index += parts)); do
  script="${suites[index]%%|*}"
  echo "== $script"
  SECONDS=0
  run_suite "$script" "${suites[index]#*|}"
  if [ -n "$problem" ]; then
    failed=1
    echo "::error file=$script,title=$script::$problem"
  fi
  table+=("| $script | $SECONDS | ${problem:-passed} |")
done
printf '%s\n' "${table[@]}" | tee -a "${GITHUB_STEP_SUMMARY:-/dev/null}"
exit "$failed"
