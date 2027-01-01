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
# Suites run side by side, but each has the processors for the games it may open: four for a
# group, one for the rest, out of PROCESSORS (those of this computer). Games that load with too
# few stall for longer than the silence that ends a connection, and a healthy suite fails.
# Each has files of its own in user:// and rooms on ports nobody else has.
set -uo pipefail
cd "$(dirname "$0")/.." || exit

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

# Prints the "path<TAB>games<TAB>green" of this part in run order, or exits 1 naming each
# suite with no green line. Games is the most that the suite may open: 4 for a group, or 1.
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
if wanted:
    found = list(dict.fromkeys(wanted))

def games(path):
    return 4 if "GamesCheck" in bases(path) else 1

def work(path):
    return meta[path]["seconds"] * games(path)

def share(paths, over):
    """Longest first, each to the one of these parts with the least to do."""
    loads = {index: 0 for index in over}
    shares = {index: [] for index in over}
    for path in sorted(paths, key=lambda path: (-work(path), path)):
        lightest = min(loads, key=loads.get)
        loads[lightest] += work(path)
        shares[lightest].append(path)
    return shares

# Groups and the rest go to different parts: after the last group of a part, one long suite
# would hold a whole computer. A part on its own runs the groups first.
groups = [path for path in found if games(path) > 1]
ones = [path for path in found if games(path) == 1]
if parts == 1:
    mine = share(groups, [0])[0] + share(ones, [0])[0]
else:
    fair = round(parts * sum(map(work, ones)) / sum(map(work, found)))
    for_ones = min(max(fair, 1), parts - 1)
    mine = (share(ones, range(for_ones)) | share(groups, range(for_ones, parts)))[part]

with open(out_path, "w", encoding="utf-8") as out:
    for path in mine:
        out.write(f"{path}\t{games(path)}\t{meta[path]['greens'][0]}\n")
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
free="${PROCESSORS:-$(nproc)}"
declare -A taken=() # processors, by the process that runs the suite
for suite in "${suites[@]}"; do
  IFS=$'\t' read -r script games green <<<"$suite"
  # A suite that wants more than there is runs alone.
  while [ "$free" -lt "$games" ] && [ "${#taken[@]}" -gt 0 ]; do
    wait -n -p ended
    free=$((free + taken[$ended]))
    unset "taken[$ended]"
  done
  run_suite "$script" "$green" &
  taken[$!]="$games"
  free=$((free - games))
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
