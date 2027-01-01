#!/usr/bin/env bash
# Usage: GODOT=<the pinned Godot> tests/run_suites.sh [<part> <parts>]
#        GODOT=<the pinned Godot> tests/run_suites.sh <suite.gd>...
#        tests/run_suites.sh --list [<part> <parts>]
# Finds the suites from the files. A suite is a script under tests/ or scenes/
# whose base is SceneTree and that is not @abstract. Each suite carries its
# green line on the extends line (`# green: <regex>`). A suite file with no
# green line fails this runner, so none is skipped. `# seconds: N` is how long the
# suite takes on GitHub, as the table of a run prints it: the parts are evened out by
# it and the longest suites start first. A wrong number only makes a run slower.
#
# Suites mostly wait for the game's own clock, so AT_ONCE of them (4) run side by side.
# Each has files of its own in user:// and rooms on ports nobody else has.
set -uo pipefail
cd "$(dirname "$0")/.."

usage() {
  sed -n '2,4s/^# //p' tests/run_suites.sh >&2
  echo "Parts count from 0." >&2
  exit 2
}

list_only=0
if [ "${1:-}" = "--list" ]; then
  list_only=1
  shift
fi
wanted=()
part=0
parts=1
if [[ "${1:-}" == *.gd ]]; then
  wanted=("$@")
elif [ "$#" -gt 0 ]; then
  [[ "$#" -eq 2 && "$1" =~ ^[0-9]+$ && "$2" =~ ^[0-9]+$ && "$1" -lt "$2" ]] || usage
  part="$1"
  parts="$2"
fi
[ "$list_only" -eq 1 ] || [ -n "${GODOT:-}" ] || usage

# Prints the "path<TAB>games<TAB>green" of this part, longest first, or exits 1 naming each
# suite with no green line. Games is "group" for a suite that opens up to four games.
discover="$(mktemp)"
if ! python3 - "$discover" "$part" "$parts" "${wanted[@]}" <<'PY'
import os, re, sys
out_path, part, parts = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
wanted = [os.path.normpath(path) for path in sys.argv[4:]]
NEW_SUITE_SECONDS = 30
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
        "seconds": NEW_SUITE_SECONDS,
    }
    seconds = re.search(r"# seconds: (\d+)", body)
    if seconds:
        meta[path]["seconds"] = int(seconds.group(1))
by_class = {item["class"]: path for path, item in meta.items() if item["class"]}

def bases(path):
    """Everything the script extends, by class name, up to the engine's own class."""
    found_bases = []
    while path in meta and meta[path]["extends"] not in found_bases:
        parent = meta[path]["extends"]
        found_bases.append(parent)
        path = (parent or "").removeprefix("res://")
        path = by_class.get(parent, path)
    return found_bases

problems = []
found = []
for path in files:
    item = meta[path]
    if "SceneTree" not in bases(path) or item["abstract"]:
        continue
    if len(item["greens"]) != 1 or item["greens"][0] == "":
        problems.append(path)
    else:
        found.append(path)
if problems:
    for path in sorted(problems):
        print(f"{path}: suite file has no green line", file=sys.stderr)
    sys.exit(1)

for path in wanted:
    if path not in found:
        sys.exit(f"{path}: not a suite")

# The longest suite left always goes to the part with the least to do.
loads = [0] * parts
mine = []
for path in sorted(found, key=lambda path: (-meta[path]["seconds"], path)):
    lightest = loads.index(min(loads))
    loads[lightest] += meta[path]["seconds"]
    if path in wanted or (not wanted and lightest == part):
        mine.append(path)

with open(out_path, "w", encoding="utf-8") as out:
    for path in mine:
        games = "group" if "GamesCheck" in bases(path) else "one"
        out.write(f"{path}\t{games}\t{meta[path]['greens'][0]}\n")
PY
then
  rm -f "$discover"
  exit 1
fi
mapfile -t suites < "$discover"
rm -f "$discover"

if [ "$list_only" -eq 1 ]; then
  printf '%s\n' "${suites[@]}"
  exit 0
fi

# Below the limit of the CI step, so that a suite that hangs is still named.
limit=10m
logs="$PWD/builds/suites"
results="$(mktemp -d)"
trap 'rm -rf "$results"' EXIT

# A suite is green only if it ends well, prints no error of its own and prints its line.
# Nothing is run again: a retry would hide a real flake.
run_suite() { # <script> <green line>; leaves its row of the table in $results
  local name log code begun problem=""
  name="$(tr / _ <<<"${1%.gd}")"
  log="$logs/$name.log"
  begun="$EPOCHSECONDS"
  # In the foreground, so that whoever measures or stops this run's process group has the game too.
  XDG_DATA_HOME="$results/$name" timeout --foreground "$limit" \
    "$GODOT" --headless --path . --script "res://$1" >"$log" 2>&1
  code=$?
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
  echo "| $1 | $((EPOCHSECONDS - begun)) | ${problem:-passed} |" >"$results/$name.row"
  # One suite at a time, or the lines of two would mix.
  {
    flock 9
    echo "== $1"
    cat "$log"
    [ -z "$problem" ] || echo "::error file=$1,title=$1::$problem"
  } 9>"$results/printing"
}

mkdir -p "$logs"
for suite in "${suites[@]}"; do
  while [ "$(jobs -rp | wc -l)" -ge "${AT_ONCE:-4}" ]; do
    wait -n
  done
  IFS=$'\t' read -r script _ green <<<"$suite"
  run_suite "$script" "$green" &
done
wait
rows=("$results"/*.row)
{
  echo "| Suite | Seconds | Result |"
  echo "| --- | --- | --- |"
  sort -t'|' -k3,3nr "${rows[@]}"
} | tee -a "${GITHUB_STEP_SUMMARY:-/dev/null}"
# Every suite must have left a row, and every row must say it passed.
[ "${#rows[@]}" -eq "${#suites[@]}" ] && ! grep -qv '| passed |$' "${rows[@]}"
