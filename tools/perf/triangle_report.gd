extends SceneTree
## The triangles of a scene, model by model, to find what to cut before a module goes over the
## 60 thousand of docs/contracts/10-assets.md (issue 92). Usage:
##   godot --headless --path . -s res://tools/perf/triangle_report.gd -- res://scenes/world/modules/module_01_parking_lot.tscn [...]

## What belongs to the scene itself and to no model.
const LOOSE: String = "(loose in the scene)"


func _initialize() -> void:
	for path: String in OS.get_cmdline_user_args():
		_report(path)
	quit()


func _report(path: String) -> void:
	# Outside the tree: the Haven joins its pieces when it enters, and which is which would be lost.
	var scene: Node = (load(path) as PackedScene).instantiate()
	var triangles: Dictionary[String, int] = {}
	var copies: Dictionary[String, int] = {}
	var total: int = 0
	for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
		var model: Node = node
		while model != scene and model.scene_file_path.is_empty():
			model = model.get_parent()
		var title: String = LOOSE if model == scene else model.scene_file_path.get_file()
		var mesh: Mesh = (node as MeshInstance3D).mesh
		var count: int = RoundedBox.triangle_count() if mesh is BoxMesh else mesh.get_faces().size() / 3
		triangles[title] = triangles.get(title, 0) + count
		copies[title] = copies.get(title, 0) + 1
		total += count
	print("%6d  %s" % [total, path])
	var titles: Array[String] = triangles.keys()
	titles.sort_custom(func(a: String, b: String) -> bool: return triangles[a] > triangles[b])
	for title: String in titles:
		print("%6d  %4.1f%%  %s, %d meshes" % [triangles[title], 100.0 * triangles[title] / total, title, copies[title]])
	scene.free()
