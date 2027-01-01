class_name DrawRangeTests
extends RefCounted
## How far the pieces of a module are drawn follows one rule. Called by tests/run_tests.gd.
## Intent: issue 92, which asks for one visibility_range_end rule (docs/CONTRACTS.md 10).

const SLACK_M: float = 0.1


static func run(equal: Callable) -> void:
	for file: String in ResourceLoader.list_directory(IslandModuleTests.FOLDER):
		var module: Node3D = (load(IslandModuleTests.FOLDER + file) as PackedScene).instantiate() as Node3D
		var ranges: Dictionary[NodePath, float] = {}
		for node: Node in module.find_children("*", "GeometryInstance3D", true, false):
			if not _has_a_script_above(node, module):
				ranges[module.get_path_to(node)] = (node as GeometryInstance3D).visibility_range_end
		MeshMerge.merge(module)
		var wrong: Array[String] = []
		for path: NodePath in ranges:
			var due: float = _due(module.get_node_or_null(path))
			if absf(ranges[path] - due) > SLACK_M:
				wrong.append("%s: %.1f m, not %.1f" % [path, ranges[path], due])
		equal.call(wrong, [] as Array[String], "%s: every piece is drawn as far as the rule says" % file)
		module.free()


## A scene with a script says by itself how far it is drawn: altar, door, sign.
static func _has_a_script_above(node: Node, module: Node) -> bool:
	while node != module:
		if node.get_script() != null:
			return true
		node = node.get_parent()
	return false


## MeshMerge frees the pieces it joins, so a range written there would do nothing.
static func _due(left: Node) -> float:
	var words: Label3D = left as Label3D
	if words != null:
		return words.pixel_size * words.font_size * SignBoard.SEEN_M_PER_EM
	return 0.0 if left == null else IslandBuilder.DRAW_RANGE_M
