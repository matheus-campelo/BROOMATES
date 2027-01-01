#!/usr/bin/env bash
# The one way to run this project's checks, alone or on a computer that other work shares:
#   tools/check.sh suites <suite.gd>...             the suites that cover a change, side by side
#   tools/check.sh scripts <script.gd>...           syntax, typing and length
#   tools/check.sh pictures <folder> <shots.gd>...  every picture in one game start (tools/pictures)
#   tools/check.sh draw-calls                       the draw call gate
#   tools/check.sh import                           only the import
# Each one gets the pinned Godot and the import first, and asks for its place once for all of it:
# call it as it is, never inside another ask. The whole set of suites runs on GitHub.
#
# Godot, the software Vulkan driver and the imports are kept for every checkout in
# ~/.cache/broommates (CHECKS_CACHE), so only the first checkout of a new import makes it.
set -euo pipefail

usage() {
  sed -n '2,7s/^# \{0,1\}//p' "${BASH_SOURCE[0]}" >&2
  exit 2
}

kind="${1:-}"
case "$kind" in
  import | draw-calls) [ "$#" -eq 1 ] || usage ;;
  suites | scripts) [ "$#" -ge 2 ] || usage ;;
  pictures)
    [ "$#" -ge 3 ] || usage
    mapfile -t paths < <(realpath -m -- "${@:2}")
    set -- pictures "${paths[@]}"
    ;;
  *) usage ;;
esac
cd "$(dirname "${BASH_SOURCE[0]}")/.."

cache="${CHECKS_CACHE:-${XDG_CACHE_HOME:-$HOME/.cache}/broommates}"
godot_dir="${GODOT_DIR:-$cache/godot-4.7.2}"
export GODOT="$godot_dir/Godot_v4.7.2-stable_linux.x86_64"
# How many suites or scripts run side by side follows from this: see tests/run_suites.sh.
export PROCESSORS="${PROCESSORS:-4}"

# MiB that each was measured to use on Linux, plus about a quarter. The guests that a hosting
# game starts leave its process group, so a reading of that group alone misses them.
IMPORT_MIB=1000
ONE_GAME_MIB=700
GROUP_MIB=1900
SCRIPT_MIB=200
VULKAN_MIB=4200
VULKAN_THREADS=4
KEPT_IMPORTS=12

import_key() {
  python3 tools/build/import_key.py
}

import_is_valid() {
  [ -d .godot/imported ] && [ "$(cat .godot/import_key 2>/dev/null)" = "$(import_key)" ]
}

# Prints the processors and the MiB that the whole run needs.
needs() {
  local processors=1 mib=0 games list ones left="$PROCESSORS"
  case "$kind" in
    suites)
      # A group needs its four processors only while its games load, and 1.6 or less nine
      # tenths of the time.
      list="$(tests/run_suites.sh --list "${@:2}")"
      processors=0
      while IFS=$'\t' read -r _ games _ && [ "$left" -gt 0 ]; do
        left=$((left - games))
        processors=$((processors + (games > 1 ? 2 : 1)))
        mib=$((mib + (games > 1 ? GROUP_MIB : ONE_GAME_MIB)))
      done <<<"$list"
      # Single games that run side by side after the groups can use more than what starts first.
      ones="$(grep -c $'\t1\t' <<<"$list" || true)"
      ones="$((ones < PROCESSORS ? ones : PROCESSORS))"
      mib="$((mib > ones * ONE_GAME_MIB ? mib : ones * ONE_GAME_MIB))"
      ;;
    scripts)
      processors="$(($# - 1 < PROCESSORS ? $# - 1 : PROCESSORS))"
      mib="$((processors * SCRIPT_MIB))"
      ;;
    pictures | draw-calls)
      processors="$VULKAN_THREADS"
      mib="$VULKAN_MIB"
      ;;
  esac
  if [ "$mib" -lt "$IMPORT_MIB" ] && ! import_is_valid && [ ! -d "$cache/import/$(import_key)" ]; then
    mib="$IMPORT_MIB"
  fi
  echo "$processors $mib"
}

# A shared computer may have a line that heavy runs wait in, each saying what it needs. Only
# copying a kept import needs no place.
if [ -z "${CHECKS_IN_PLACE:-}" ] && command -v infinitary-load-axi >/dev/null \
    && read -r processors mib < <(needs "$@") && [ "$mib" -gt 0 ]; then
  export CHECKS_IN_PLACE=1
  exec infinitary-load-axi run --processors "$processors" --memory-mib "$mib" -- \
    "$PWD/tools/check.sh" "$@"
fi

# Makes .godot what an import of these files would leave. A kept import of the very same files
# is copied; otherwise Godot imports over the newest kept one, and only what changed is redone.
bring_import() {
  local key log=builds/import.log newest
  if import_is_valid; then
    echo "Import: still valid"
    return
  fi
  key="$(import_key)"
  mkdir -p .godot builds
  if [ -d "$cache/import/$key" ]; then
    touch "$cache/import/$key"
    cp -a "$cache/import/$key/." .godot/
    echo "Import: reused"
    return
  fi
  newest="$(find "$cache/import" -mindepth 1 -maxdepth 1 -type d -printf '%T@ %p\n' | sort -rn | sed -n '1s/^[^ ]* //p')"
  if [ -n "$newest" ] && [ ! -d .godot/imported ]; then
    cp -a "$newest/." .godot/
  fi
  rm -f .godot/import_key
  "$GODOT" --headless --path . --import --quit >"$log" 2>&1 || { cat "$log"; return 1; }
  # Godot can report a broken asset or script and still end with success.
  if grep -E "^(SCRIPT )?ERROR:" "$log"; then
    echo "::error::Godot import reported errors, see $log"
    return 1
  fi
  key="$(import_key)" # the import itself may have written a new .import or .uid
  echo "$key" >.godot/import_key
  rm -rf "$cache/import.part"
  mkdir "$cache/import.part"
  (cd .godot && cp -a imported ./*.cfg ./*.bin import_key .gdignore "$cache/import.part/")
  rm -rf "$cache/import/$key"
  mv "$cache/import.part" "$cache/import/$key"
  find "$cache/import" -mindepth 1 -maxdepth 1 -type d -printf '%T@ %p\n' | sort -rn \
    | sed -n "$((KEPT_IMPORTS + 1)),\$s/^[^ ]* //p" | xargs -r -d '\n' rm -rf
  echo "Import: made"
}

# What checkouts share is changed by one of them at a time.
mkdir -p "$cache/import"
{
  flock 9
  tools/build/fetch_godot.sh "$godot_dir"
  bring_import
  case "$kind" in
    pictures | draw-calls) driver="$(tools/build/fetch_mesa.sh "$cache/mesa")" ;;
  esac
} 9>"$cache/lock"

# The real renderer, in a window on a virtual screen.
on_software_vulkan() {
  VK_DRIVER_FILES="$driver" LP_NUM_THREADS="$VULKAN_THREADS" \
    xvfb-run -a -s "-screen 0 1920x1080x24" "$GODOT" --path . --resolution 1920x1080 \
    --audio-driver Dummy --rendering-driver vulkan --rendering-method forward_plus "$@"
}

case "$kind" in
  suites) tests/run_suites.sh "${@:2}" ;;
  scripts) tests/check_scripts.sh "${@:2}" ;;
  pictures)
    mkdir -p "$2"
    on_software_vulkan -s res://tools/pictures/take_pictures.gd -- "${@:2}"
    ;;
  draw-calls) on_software_vulkan -s res://tools/perf/draw_budget_check.gd ;;
esac
