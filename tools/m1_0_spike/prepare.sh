#!/usr/bin/env bash
# Builds DIR/project, a copy of this repository plus the pinned candidate addons,
# and DIR/godot. The addons never enter the repository.
# Usage: prepare.sh DIR [netfox] [twovoip] [steam-server]
set -euo pipefail
dir=$(mkdir -p "$1" && cd "$1" && pwd)
repo=$(cd "$(dirname "$0")/../.." && pwd)
shift

fetch() { # URL SHA256 TARGET_DIR
  mkdir -p "$dir/downloads" "$3"
  local zip="$dir/downloads/$2.zip"
  [ -f "$zip" ] || curl -sSfL --retry 5 --max-time 120 -o "$zip" "$1"
  echo "$2  $zip" | sha256sum --check --quiet
  unzip -qo "$zip" -d "$3"
}

fetch https://github.com/godotengine/godot/releases/download/4.7.2-stable/Godot_v4.7.2-stable_linux.x86_64.zip \
  cadd3204e728a35d3f13adb7fd0d7902636b79f6b95c40c265eb73b6c35329e4 "$dir/engine"
ln -sf "$dir/engine/Godot_v4.7.2-stable_linux.x86_64" "$dir/godot"

mkdir -p "$dir/project/addons"
rsync -a --exclude .git --exclude .godot --exclude /addons "$repo/" "$dir/project/"

for addon in "$@"; do
  case $addon in
    netfox)
      fetch https://github.com/foxssake/netfox/releases/download/v1.49.12/netfox.v1.49.12.zip \
        7c95c749ee818168aabe9385f6411eb62002fbf8e9aa2e9ab6b3352aabd8012d "$dir/netfox"
      cp -r "$(find "$dir/netfox" -type d -path '*/addons')"/. "$dir/project/addons/"
      # The editor plugin would register these; the spike starts netfox by itself.
      {
        printf '\n[autoload]\n\n'
        sed -n '/^const AUTOLOADS/,/^]/p' "$dir/project/addons/netfox/netfox.gd" |
          sed -nE 's/.*"name": "(.*)",/\1/p; s/.*"path": ROOT \+ "(.*)"/\1/p' |
          paste - - | while read -r name path; do echo "$name=\"*res://addons/netfox$path\""; done
        printf '\n[netfox]\n\nevents/enabled=false\n'
      } >>"$dir/project/project.godot" ;;
    twovoip)
      fetch https://github.com/goatchurchprime/two-voip-godot-4/releases/download/v7.0.2/TwoVoIP.zip \
        1c7f961802a57097f12ad41160dc830d62a3c181a7cef6cebad57eabb410551c "$dir/twovoip"
      cp -r "$(find "$dir/twovoip" -type d -path '*/addons/twovoip')" "$dir/project/addons/"
      printf '[audio]\n\ndriver/enable_input=true\n' >"$dir/project/override.cfg" ;;
    steam-server)
      fetch https://codeberg.org/godotsteam/godotsteam-server/releases/download/v4.13-gde/godotsteam-server-4.13-gdextension-plugin-4.4.zip \
        e0446374a261182cd3a61a21e17bfd077f436f13aff3cf2a00d7544fe6f3d7e9 "$dir/steam-server"
      cp -r "$dir/steam-server/addons/." "$dir/project/addons/"
      # Valve's library looks for the rest of itself under HOME.
      fetch https://media.steampowered.com/client/steamcmd_bins_linux.zip.436e41ab00db49835f88d53b537b00c3fc2856fd \
        d9ecd48d7943dbeaafcfafbdef3307a57e4f31188885c371a2e817a6b708620f "$dir/steam-client"
      mkdir -p "$dir/steam-home/.steam"
      ln -sfn "$dir/steam-client/linux64" "$dir/steam-home/.steam/sdk64" ;;
  esac
done
# A native addon can abort the first import of a clean cache; the second is the real one.
"$dir/godot" --headless --path "$dir/project" --import --quit >"$dir/import1.log" 2>&1 || true
"$dir/godot" --headless --path "$dir/project" --import --quit >"$dir/import2.log" 2>&1
