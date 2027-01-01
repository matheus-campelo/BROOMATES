"""Prints one fingerprint of all that Godot's import reads, edits without a commit included.

While it stays the same, the .godot folder of any checkout is as good as a new import.
Of a script the import keeps only what it declares, and of a scene or resource only its
first line, which has its uid: editing what comes after changes nothing in .godot.
"""
import hashlib
import re
import subprocess

DECLARES = re.compile(rb"^(?:class_name|extends|@tool|@abstract|@icon)\b[^#\n]*", re.M)
NOT_READ = [":!docs/", ":!tools/blender/", ":!.github/", ":!*.md", ":!*.sh", ":!*.py"]


def what_import_reads(path: str) -> bytes:
    with open(path, "rb") as file:
        if path.endswith((".tscn", ".tres")):
            return file.readline()
        body = file.read()
    return b"\n".join(DECLARES.findall(body)) if path.endswith(".gd") else body


listed = subprocess.run(
    ["git", "ls-files", "-z", "--cached", "--others", "--exclude-standard", "--", ".", *NOT_READ],
    capture_output=True, check=True,
).stdout.decode()
key = hashlib.sha256()
for path in sorted(set(listed.split("\0")) - {""}):
    try:
        content = what_import_reads(path)
    except FileNotFoundError:  # deleted, and the deletion has no commit yet
        continue
    key.update(f"{path}\0{hashlib.sha256(content).hexdigest()}\n".encode())
print(key.hexdigest())
