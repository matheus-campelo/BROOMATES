#!/usr/bin/env bash
# Usage: GODOT=<the pinned Godot> tests/run_suites.sh [<part> <parts>]
#        tests/run_suites.sh --list [<part> <parts>]
# Finds the suites from the files. A suite is a script under tests/ or scenes/
# whose base is SceneTree and that is not @abstract. Each suite carries its
# green line on the extends line (`# green: <regex>`). A suite file with no
# green line fails this runner, so none is skipped. `# order: N` keeps today's
# order; a new suite with no order number runs after those, by path.
#
# CI runs every part at once, each on a computer of its own. The suites play in real
# time with up to four games each: side by side on one computer they would take each
# other's processor, ports, player numbers (LocalIdentity) and files in user://.
set -uo pipefail
cd "$(dirname "$0")/.."

list_only=0
if [ "${1:-}" = "--list" ]; then
  list_only=1
  shift
fi
part="${1:-0}"
parts="${2:-1}"
if [ "$list_only" -eq 0 ] && { [ -z "${GODOT:-}" ] || [ "$part" -ge "$parts" ]; }; then
  echo "Usage: GODOT=<the pinned Godot> tests/run_suites.sh [<part> <parts>], parts from 0" >&2
  exit 2
fi
if [ "$part" -ge "$parts" ]; then
  echo "Usage: tests/run_suites.sh --list [<part> <parts>], parts from 0" >&2
  exit 2
fi

# Prints "path<TAB>green" in run order, or exits 1 naming each suite with no green line.
discover="$(mktemp)"
if ! python3 - "$discover" <<'PY'
import os, re, sys
out_path = sys.argv[1]
roots = ["tests", "scenes"]
files = []
for root in roots:
    for dirpath, _, names in os.walk(root):
        for name in names:
            if name.endswith(".gd"):
                files.append(os.path.join(dirpath, name))
meta = {}
for path in files:
    body = open(path, encoding="utf-8", errors="replace").read()
    class_name = re.search(r"^class_name\s+(\w+)", body, re.M)
    extends = re.search(r"^extends\s+(\S+)", body, re.M)
    meta[path] = {
        "class": class_name.group(1) if class_name else None,
        "extends": extends.group(1).strip('"') if extends else None,
        "abstract": bool(re.search(r"^@abstract\b", body, re.M)),
        "greens": [line.strip() for line in re.findall(r"# green: (.*)", body)],
        "order": None,
    }
    order = re.search(r"# order: (\d+)", body)
    if order:
        meta[path]["order"] = int(order.group(1))
by_class = {item["class"]: path for path, item in meta.items() if item["class"]}

def reaches_scene_tree(path, seen=None):
    seen = seen or set()
    if path in seen:
        return False
    seen.add(path)
    parent = meta[path]["extends"]
    if parent == "SceneTree":
        return True
    if parent in by_class:
        return reaches_scene_tree(by_class[parent], seen)
    if parent and parent.startswith("res://"):
        rel = parent[len("res://"):]
        if rel in meta:
            return reaches_scene_tree(rel, seen)
    return False

problems = []
found = []
for path in files:
    item = meta[path]
    if not reaches_scene_tree(path) or item["abstract"]:
        continue
    if len(item["greens"]) != 1 or item["greens"][0] == "":
        problems.append(path)
    else:
        found.append(path)
if problems:
    for path in sorted(problems):
        print(f"{path}: suite file has no green line", file=sys.stderr)
    sys.exit(1)

def sort_key(path):
    order = meta[path]["order"]
    if order is None:
        return (1, 0, path)
    return (0, order, path)

with open(out_path, "w", encoding="utf-8") as out:
    for path in sorted(found, key=sort_key):
        out.write(f"{path}\t{meta[path]['greens'][0]}\n")
PY
then
  rm -f "$discover"
  exit 1
fi
mapfile -t suites < "$discover"
rm -f "$discover"

if [ "$list_only" -eq 1 ]; then
  for ((index = part; index < ${#suites[@]}; index += parts)); do
    printf '%s\n' "${suites[index]}"
  done
  exit 0
fi

# Below the limit of the CI step, so that a suite that hangs is still named.
limit=10m
logs=builds/suites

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
  script="${suites[index]%%$'\t'*}"
  echo "== $script"
  SECONDS=0
  run_suite "$script" "${suites[index]#*$'\t'}"
  if [ -n "$problem" ]; then
    failed=1
    echo "::error file=$script,title=$script::$problem"
  fi
  table+=("| $script | $SECONDS | ${problem:-passed} |")
done
printf '%s\n' "${table[@]}" | tee -a "${GITHUB_STEP_SUMMARY:-/dev/null}"
exit "$failed"
