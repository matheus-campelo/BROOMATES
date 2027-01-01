#!/usr/bin/env bash
# Usage: GODOT=<the pinned Godot> tests/check_scripts.sh [<script.gd>...]
# Checks the syntax, the typing and the length of the scripts given, or of every script.
set -uo pipefail
cd "$(dirname "$0")/.." || exit

# Called back by xargs below, once per script.
if [ "${1:-}" = "--one" ]; then
  output="$("$GODOT" --headless --path . --check-only -s "res://$2" 2>&1)"
  code=$?
  if [ "$code" -ne 0 ] || grep -qE "SCRIPT ERROR:|Parse Error:" <<<"$output"; then
    printf '%s\n::error file=%s::GDScript --check-only failed.\n' "$output" "$2"
    exit 1
  fi
  exit 0
fi

scripts=("$@")
if [ "$#" -eq 0 ]; then
  mapfile -t scripts < <(git ls-files --cached --others --exclude-standard -- '*.gd' ':!addons/' | sort)
fi
echo "Checking ${#scripts[@]} scripts"

failed=0
# The limit of AGENTS.md, in lines that do something: each ";" outside a string or a comment
# is one more line, so that squeezing a script does not get it under the limit.
python3 - "${scripts[@]}" <<'PY' || failed=1
import sys
LIMIT = 250

def effective_lines(path):
    count = 0
    for line in open(path, errors="ignore"):
        count += 1
        in_string = escaped = False
        for char in line:
            if in_string:
                if escaped:
                    escaped = False
                elif char == "\\":
                    escaped = True
                elif char == '"':
                    in_string = False
            elif char == '"':
                in_string = True
            elif char == "#":
                break
            elif char == ";":
                count += 1
    return count

too_long = [(path, count) for path in sys.argv[1:] if (count := effective_lines(path)) > LIMIT]
for path, count in too_long:
    print(f"::error file={path}::{count} effective lines, over {LIMIT}: split the script, do not squeeze it with semicolons")
sys.exit(bool(too_long))
PY

printf '%s\0' "${scripts[@]}" | xargs -0 -P "${PROCESSORS:-$(nproc)}" -n 1 "$0" --one || failed=1
exit "$failed"
