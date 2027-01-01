#!/usr/bin/env bash
# Usage: tools/build/fetch_godot.sh <folder>
# Puts in the folder the Godot pinned in docs/DEPENDENCIES.md for this computer (Linux, or Windows
# under Git Bash), with the export templates of the two platforms the game ships on. Installs nothing: with the
# `._sc_` file, Godot keeps settings and templates beside itself.
set -euo pipefail

folder="$1"
release="https://github.com/godotengine/godot/releases/download/4.7.2-stable"
source="https://raw.githubusercontent.com/godotengine/godot/4.7.2-stable"
templates="editor_data/export_templates/4.7.2.stable"

if [ -f "$folder/complete" ]; then
  exit 0
fi
mkdir -p "$folder/$templates"

fetch() { # <address> <file name> <sha512>
  echo "Downloading $2..."
  curl -fsSL --retry 3 -o "$folder/$2" "$1/$2"
  echo "$3  $folder/$2" | sha512sum --check --quiet
}

case "$(uname -s)" in
  MINGW* | MSYS*)
    editor=Godot_v4.7.2-stable_win64.exe.zip
    editor_sum=83decd58fdf67b9d657958a1ae6bf1929c20785315a81effe245874cdc57acb709bf868e00778a96984338c1b29dafdb453c6847747694621c6ecf5da2259993
    ;;
  *)
    editor=Godot_v4.7.2-stable_linux.x86_64.zip
    editor_sum=9aa00f7a605200940bce3027a567b782f49bd8e940dd06ae9e987bd65aee1b1467edd56ed84fcdcbdd44354bf613bdbb4e5d2913e925850368e150c59ed54c65
    ;;
esac
fetch "$release" "$editor" "$editor_sum"
fetch "$release" Godot_v4.7.2-stable_export_templates.tpz \
  ca4d71c4d7b81dfc15d1a98baa07534aa95b03fdda78a0075b06672e1648d2e5f40980c9adc28d23e1b92e732ee7bf3461997aa804af74ec2fcd7a93ccb84079
# Every copy of the game has to carry the engine's licences.
fetch "$source" COPYRIGHT.txt \
  265ab84cd535e76bea262212bceb22fad705bfb336f99aa634db2df4453bacadcf0f4eb0b0483fb7dbbbd27f0ae6b0e3f03082616cb18f5818a1303f06f95246

files=(version.txt linux_release.x86_64 windows_release_x86_64.exe)
case "$(uname -s)" in
  MINGW* | MSYS*)
    # Git Bash may come without unzip; the tar of Windows opens a zip.
    tar="$(cygpath -u "$SYSTEMROOT")/System32/tar.exe"
    "$tar" -xf "$folder/$editor" -C "$folder"
    "$tar" -xf "$folder/Godot_v4.7.2-stable_export_templates.tpz" -C "$folder/$templates" \
      --strip-components=1 "${files[@]/#/templates/}"
    ;;
  *)
    unzip -q -o "$folder/$editor" -d "$folder"
    unzip -q -o -j "$folder/Godot_v4.7.2-stable_export_templates.tpz" "${files[@]/#/templates/}" \
      -d "$folder/$templates"
    ;;
esac
rm "$folder/$editor" "$folder/Godot_v4.7.2-stable_export_templates.tpz"
touch "$folder/._sc_" "$folder/complete"
