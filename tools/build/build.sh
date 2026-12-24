#!/usr/bin/env bash
# Usage: tools/build/build.sh
# Turns the current commit into the two zips that friends install, in builds/.
# Runs on Linux from a clean clone; needs git, curl, unzip, zip and, for Godot, fontconfig.
# GODOT_DIR says where the pinned Godot is or goes; without it, builds/godot.
set -euo pipefail
cd "$(dirname "$0")/../.."

fail() {
  echo "BUILD FAILED: $*" >&2
  exit 1
}

version="$(sed -n 's/^config\/version="\(.*\)"$/\1/p' project.godot)"
commit="$(git rev-parse HEAD)"
godot_dir="$(realpath -m "${GODOT_DIR:-builds/godot}")"
godot="$godot_dir/Godot_v4.7.2-stable_linux.x86_64"
work="$PWD/builds/work"
name="BROOMMATES-$version"

if [ -n "$(git status --porcelain)" ]; then
  fail "there are changes without a commit, so nobody could tell what is in this build."
fi
# The tag is made when a build goes to friends. Two builds with the same number
# would enter each other's rooms and disagree about the game.
if tagged="$(git rev-parse --quiet --verify "refs/tags/v$version^{commit}")" \
    && [ "$tagged" != "$commit" ]; then
  fail "version $version already went to friends. Raise config/version in project.godot."
fi

tools/build/fetch_godot.sh "$godot_dir"
rm -rf "$work"
mkdir -p "$work"
# Keeps Godot from importing its own downloads and earlier builds.
touch builds/.gdignore

run_godot() { # <log name> <arguments...>
  local log="$work/$1.log"
  shift
  "$godot" --headless --path . "$@" >"$log" 2>&1 || { cat "$log"; fail "godot $*"; }
  # Godot can report a broken asset or script and still end with success.
  if grep -E "^(SCRIPT )?ERROR:" "$log"; then
    fail "godot $*"
  fi
}

run_godot import --import
for platform in windows linux; do
  mkdir -p "$work/$platform/$name/licencas"
done
run_godot export_windows --export-release "Windows Desktop" "$work/windows/$name/BROOMMATES.exe"
run_godot export_linux --export-release "Linux/X11" "$work/linux/$name/BROOMMATES.x86_64"

# Some faults exist only in an exported game: from the project folder Godot still
# finds files that the export leaves out. The menu shows the wizards, so opening it
# is enough to load their model.
opened="$work/opened.log"
HOME="$work/home" timeout 120 "$work/linux/$name/BROOMMATES.x86_64" \
  --headless --verbose --quit-after 120 >"$opened" 2>&1 \
    || fail "the exported game did not open; see $opened"
if grep -E "^(SCRIPT )?ERROR:|FALHA DE ASSET" "$opened"; then
  fail "the exported game opened with errors."
fi
grep -m1 "Completed load for: 'res://assets/models/char_wizard.glb'" "$opened" \
    || fail "the exported game never loaded the wizard."

for platform in windows linux; do
  folder="$work/$platform/$name"
  sed -e "s/{VERSAO}/$version/" -e "s/{COMMIT}/${commit:0:7}/" tools/build/LEIA-ME.txt >"$folder/LEIA-ME.txt"
  cp "$godot_dir/COPYRIGHT.txt" "$folder/licencas/godot.txt"
  cp addons/godotsteam/license.md "$folder/licencas/godotsteam.txt"
  cat addons/twovoip/LICENSE addons/twovoip/THIRD_PARTY_NOTICES.txt >"$folder/licencas/twovoip.txt"
  rm -f "builds/$name-$platform.zip"
  (cd "$work/$platform" && zip -q -r "../../$name-$platform.zip" "$name")
done
echo "Version $version, commit $commit:"
sha256sum "builds/$name-windows.zip" "builds/$name-linux.zip"
