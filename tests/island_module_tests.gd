class_name IslandModuleTests
extends RefCounted
## What every module of the night's island must be, whoever builds it. Called by
## tests/run_tests.gd.
## Intent: docs/CONTRACTS.md 1 (solid and opaque means layers 1 and 10, or the Mannequin
## sees through it), 3 (where the next module connects) and 10 (the budget of a module).

const FOLDER: String = "res://scenes/world/modules/"
const WORLD_STATIC_AND_LOS: int = 1 | 1 << 9
const MAX_TRIANGLES: int = 60000
const MAX_SHADOW_LIGHTS: int = 2


## The arguments of equal are (actual, expected, label).
func run(tree: SceneTree, equal: Callable) -> void:
	for file: String in ResourceLoader.list_directory(FOLDER):
		var module: Node3D = (load(FOLDER + file) as PackedScene).instantiate() as Node3D
		tree.root.add_child(module)
		equal.call(_see_through(module), [], "%s: whatever is solid also blocks the view" % file)
		equal.call(_connectors(module) > 0, true, "%s: the next module has somewhere to connect" % file)
		equal.call([_triangles(module) <= MAX_TRIANGLES, _shadow_lights(module) <= MAX_SHADOW_LIGHTS],
				[true, true], "%s: within the budget of a module" % file)
		module.free()


func _see_through(module: Node3D) -> Array:
	return module.find_children("*", "StaticBody3D", true, false).filter(func(body: Node) -> bool:
		return (body as StaticBody3D).collision_layer & WORLD_STATIC_AND_LOS != WORLD_STATIC_AND_LOS
	).map(func(body: Node) -> String: return module.get_path_to(body))


func _connectors(module: Node3D) -> int:
	return module.find_children("*", "Marker3D", true, false).filter(func(marker: Node) -> bool:
		return marker.is_in_group(&"module_connectors")).size()


## What the player sees: the mesh that only casts the shadows repeats the same pieces.
func _triangles(module: Node3D) -> int:
	var total: int = 0
	for node: Node in module.find_children("*", "MeshInstance3D", true, false):
		var piece: MeshInstance3D = node as MeshInstance3D
		if piece.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			total += piece.mesh.get_faces().size() / 3
	return total


func _shadow_lights(module: Node3D) -> int:
	return module.find_children("*", "Light3D", true, false).filter(func(light: Node) -> bool:
		return (light as Light3D).shadow_enabled).size()
