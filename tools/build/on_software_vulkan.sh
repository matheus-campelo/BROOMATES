#!/usr/bin/env bash
# Usage: tools/build/on_software_vulkan.sh <mesa folder> <program> [arguments]
# Runs the program in a window on a virtual screen, drawing with Mesa's software Vulkan.
set -euo pipefail

driver="$("$(dirname "$0")/fetch_mesa.sh" "$1")"
shift
VK_DRIVER_FILES="$driver" LP_NUM_THREADS="${LP_NUM_THREADS:-4}" \
  exec xvfb-run -a -s "-screen 0 1920x1080x24" "$@" --audio-driver Dummy --rendering-driver vulkan
