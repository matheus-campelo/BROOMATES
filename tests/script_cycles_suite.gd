extends SceneTree # seconds: 5 # green: script cycles green: [0-9]+ loops
## Fails on a reference loop between scripts that is new, a script that joins one, or a
## baseline loop that no longer matches the code. Today's loops: tests/script_cycles_baseline.txt.
## Loops are groups of GDScript files under scenes/, autoload/ and data/ that name each other.
## The suite prints every loop it finds.

const ScriptRefs = preload("res://tests/script_cycles/script_refs.gd")
const LoopFinder = preload("res://tests/script_cycles/loop_finder.gd")
const LoopBaseline = preload("res://tests/script_cycles/loop_baseline.gd")


func _init() -> void:
	var graph: Dictionary[String, PackedStringArray] = ScriptRefs.read_graph()
	var loops: Array[PackedStringArray] = LoopFinder.find_loops(graph)
	for loop: PackedStringArray in loops:
		print("loop: %s" % ", ".join(loop))
	var found: PackedStringArray = LoopBaseline.problems(loops, graph, LoopBaseline.read_baseline())
	for line: String in found:
		print(line)
	if not found.is_empty():
		quit(1)
		return
	var largest: int = loops[0].size() if not loops.is_empty() else 0
	print("script cycles green: %d loops, largest %d of %d scripts" % [loops.size(), largest, graph.size()])
	quit(0)
