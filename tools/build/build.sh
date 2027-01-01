#!/usr/bin/env bash
# Usage: tools/build/build.sh
# Turns the current commit into the zip that friends on this system install, in builds/, with
# its shaders already compiled. Run it on Linux for the Linux zip and on Windows (Git Bash) for
# the Windows zip: only Windows compiles the Direct3D 12 shaders. Runs on a fresh clone.
# Linux needs git with git-lfs, curl, unzip, zip, xvfb and, for Godot, fontconfig.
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
work="$PWD/builds/work"
name="BROOMMATES-$version"
# An export compiles the shaders only with a renderer: Godot without a window has none.
case "$(uname -s)" in
  Linux)
    platform=linux
    preset="Linux/X11"
    program=BROOMMATES.x86_64
    godot="$godot_dir/Godot_v4.7.2-stable_linux.x86_64"
    renderer=(tools/build/on_software_vulkan.sh "$PWD/builds/mesa" "$godot")
    ;;
  MINGW* | MSYS*)
    platform=windows
    preset="Windows Desktop"
    program=BROOMMATES.exe
    godot="$godot_dir/Godot_v4.7.2-stable_win64_console.exe"
    renderer=("$godot" --rendering-driver d3d12 --audio-driver Dummy)
    ;;
  *) fail "this system has no build: use Linux or Windows." ;;
esac

if [ -n "$(git status --porcelain)" ]; then
  fail "there are changes without a commit, so nobody could tell what is in this build."
fi
# The tag is made when a build goes to friends. Two builds with the same number
# would enter each other's rooms and disagree about the game.
if tagged="$(git rev-parse --quiet --verify "refs/tags/v$version^{commit}")" \
    && [ "$tagged" != "$commit" ]; then
  fail "version $version already went to friends. Raise config/version in project.godot."
fi

# The editor with a window saves project.godot again, without its comments. It had no changes,
# so putting it back loses nothing and the next build does not find one.
trap 'git checkout -q -- project.godot' EXIT
git lfs pull --exclude="docs/"
tools/build/fetch_godot.sh "$godot_dir"
rm -rf "$work"
mkdir -p "$work"
# Keeps Godot from importing its own downloads and earlier builds.
touch builds/.gdignore

# Godot 4.7.2 fault: compiling the shaders of a scene, it logs this five times for each Label3D,
# which is not in a tree yet. A project with one label and nothing else logs it, and the copy
# is the same without it, so that one message is not a failed build.
label_error='^ERROR: Condition "!is_inside_tree\(\)" is true\. Returning: Transform3D\(\)'

run_godot() { # <log name> <command>...
  local log="$work/$1.log"
  shift
  "$@" >"$log" 2>&1 || { cat "$log"; fail "$*"; }
  # Godot can report a broken asset or script and still end with success.
  if sed -E "/$label_error/{N;/get_global_transform/d}" "$log" | grep -E "^(SCRIPT )?ERROR:"; then
    fail "$*"
  fi
}

folder="$work/$platform/$name"
mkdir -p "$folder/licencas"
run_godot import "$godot" --headless --path . --import
run_godot export "${renderer[@]}" --path . --export-release "$preset" "$folder/$program"
# Without them, each effect stops the first match of a friend while its shader compiles.
grep -q -a "shader_cache" "$folder/BROOMMATES.pck" || fail "the copy carries no compiled shaders."

# Some faults exist only in an exported game: from the project folder Godot still
# finds files that the export leaves out. The menu shows the wizards, so opening it
# is enough to load their model.
opened="$work/opened.log"
HOME="$work/home" APPDATA="$work/home" timeout 120 "$folder/$program" \
  --headless --verbose --quit-after 120 >"$opened" 2>&1 \
    || fail "the exported game did not open; see $opened"
if grep -E "^(SCRIPT )?ERROR:|FALHA DE ASSET" "$opened"; then
  fail "the exported game opened with errors."
fi
grep -m1 "Completed load for: 'res://assets/models/char_wizard.glb'" "$opened" \
    || fail "the exported game never loaded the wizard."

sed -e "s/{VERSAO}/$version/" -e "s/{COMMIT}/${commit:0:7}/" tools/build/LEIA-ME.txt >"$folder/LEIA-ME.txt"
cp "$godot_dir/COPYRIGHT.txt" "$folder/licencas/godot.txt"
cp addons/godotsteam/license.md "$folder/licencas/godotsteam.txt"
cat addons/twovoip/LICENSE addons/twovoip/THIRD_PARTY_NOTICES.txt >"$folder/licencas/twovoip.txt"
zip_file="builds/$name-$platform.zip"
rm -f "$zip_file"
if [ "$platform" = windows ]; then
  # Git Bash has no zip; the tar of Windows writes one.
  "$(cygpath -u "$SYSTEMROOT")/System32/tar.exe" -a -cf "$zip_file" -C "$work/$platform" "$name"
else
  (cd "$work/$platform" && zip -q -r "../../../$zip_file" "$name")
fi
echo "Version $version, commit $commit:"
du -h "$zip_file" "$folder/BROOMMATES.pck"
sha256sum "$zip_file"
