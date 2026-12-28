extends RefCounted
## Finds the reference loops: groups of two or more scripts that reach each other.
## A script's loop is every script it reaches that also reaches back to it.


static func find_loops(graph: Dictionary[String, PackedStringArray]) -> Array[PackedStringArray]:
	var reach: Dictionary[String, Dictionary] = {}
	for start: String in graph:
		reach[start] = _reachable(graph, start)
	var assigned: Dictionary[String, bool] = {}
	var loops: Array[PackedStringArray] = []
	for start: String in graph:
		if assigned.has(start):
			continue
		var members: PackedStringArray = [start]
		for other: String in reach[start]:
			if other != start and reach[other].has(start):
				members.append(other)
		if members.size() < 2:
			continue
		for member: String in members:
			assigned[member] = true
		members.sort()
		loops.append(members)
	loops.sort_custom(_larger_first)
	return loops


static func _reachable(graph: Dictionary[String, PackedStringArray], start: String) -> Dictionary:
	var seen: Dictionary = {}
	var queue: Array[String] = [start]
	while not queue.is_empty():
		var node: String = queue.pop_back()
		for target: String in graph[node]:
			if not seen.has(target):
				seen[target] = true
				queue.append(target)
	return seen


static func _larger_first(a: PackedStringArray, b: PackedStringArray) -> bool:
	if a.size() != b.size():
		return a.size() > b.size()
	return a[0] < b[0]
