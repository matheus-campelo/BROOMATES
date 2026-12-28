extends RefCounted
## The committed list of reference loops, tests/script_cycles_baseline.txt: one loop per
## line, its scripts separated by spaces. A loop that matches no line is new or joined;
## a line that matches no loop is stale. Both fail, so the list only ratchets down.

const BASELINE_PATH: String = "res://tests/script_cycles_baseline.txt"


static func read_baseline() -> Array[PackedStringArray]:
	var loops: Array[PackedStringArray] = []
	if not FileAccess.file_exists(BASELINE_PATH):
		push_error("FAIL: missing %s" % BASELINE_PATH)
		return loops
	for line: String in FileAccess.get_file_as_string(BASELINE_PATH).split("\n"):
		var trimmed: String = line.strip_edges()
		if trimmed.is_empty() or trimmed.begins_with("#"):
			continue
		var members: PackedStringArray = trimmed.split(" ", false)
		members.sort()
		loops.append(members)
	return loops


static func problems(current: Array[PackedStringArray], graph: Dictionary[String, PackedStringArray], baseline: Array[PackedStringArray]) -> PackedStringArray:
	var known: Dictionary[String, bool] = {}
	var baseline_keys: Dictionary[String, bool] = {}
	for loop: PackedStringArray in baseline:
		baseline_keys[_key(loop)] = true
		for script: String in loop:
			known[script] = true
	var current_keys: Dictionary[String, bool] = {}
	for loop: PackedStringArray in current:
		current_keys[_key(loop)] = true
	var found: PackedStringArray = []
	for loop: PackedStringArray in current:
		if baseline_keys.has(_key(loop)):
			continue
		var fresh: PackedStringArray = _fresh_members(loop, known)
		if fresh.is_empty():
			found.append("FAIL: loop of %d scripts is not in the baseline: %s" % [loop.size(), ", ".join(loop)])
		else:
			found.append_array(_new_links(loop, fresh, graph))
	for loop: PackedStringArray in baseline:
		if not current_keys.has(_key(loop)):
			found.append("FAIL: baseline loop no longer matches the code: %s. If it shrank, replace its line with the loop the suite printed." % ", ".join(loop))
	return found


static func _key(loop: PackedStringArray) -> String:
	return "\n".join(loop)


static func _fresh_members(loop: PackedStringArray, known: Dictionary[String, bool]) -> PackedStringArray:
	var fresh: PackedStringArray = []
	for script: String in loop:
		if not known.has(script):
			fresh.append(script)
	return fresh


static func _new_links(loop: PackedStringArray, fresh: PackedStringArray, graph: Dictionary[String, PackedStringArray]) -> PackedStringArray:
	var links: PackedStringArray = []
	for source: String in loop:
		for target: String in graph[source]:
			if loop.has(target) and (fresh.has(source) or fresh.has(target)):
				links.append("FAIL: link %s -> %s closes a reference loop of %d scripts" % [source, target, loop.size()])
	return links
