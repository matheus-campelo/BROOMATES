#!/usr/bin/env bash
# Usage: tools/build/fetch_mesa.sh <folder>
# Prints the driver file of Mesa's software Vulkan, which draws the real frame on a computer
# with no graphics card. Uses the one installed; without it, unpacks Ubuntu's package in the
# folder, which needs no administrator.
set -euo pipefail

installed="$(find /usr/share/vulkan/icd.d -name 'lvp_icd*.json' 2>/dev/null | head -n 1 || true)"
if [ -n "$installed" ]; then
  echo "$installed"
  exit 0
fi
folder="$(realpath -m "$1")"
driver="$folder/lvp_icd.json"
if [ ! -f "$driver" ]; then
  rm -rf "$folder"
  mkdir -p "$folder"
  (cd "$folder" && apt-get download mesa-vulkan-drivers >&2 && dpkg-deb -x ./*.deb . && rm ./*.deb)
  library="$(find "$folder" -name libvulkan_lvp.so)"
  sed "s#\"library_path\": *\"[^\"]*\"#\"library_path\": \"$library\"#" \
    "$folder"/usr/share/vulkan/icd.d/lvp_icd*.json >"$driver.part"
  mv "$driver.part" "$driver"
fi
echo "$driver"
