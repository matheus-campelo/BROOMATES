class_name NextRoomTests
extends RefCounted
## No lamp, hood or torn sheet of a room of the market reaches the room beside it, whose walls
## touch its own. Called by tests/run_tests.gd.
## Intent: docs/contracts/10-assets.md 10 and docs/progress/m4.md M4.5a and M4.6c.

const ALTAR: PackedScene = preload("res://scenes/objects/spell_altar.tscn")
const SPELL: SpellData = preload("res://data/spells/swap.tres")


## The arguments of equal are (actual, expected, label).
static func run(tree: SceneTree, equal: Callable) -> void:
	for path: String in IslandLayout.MODULE_SCENES.values():
		var room: Node3D = (load(path) as PackedScene).instantiate() as Node3D
		tree.root.add_child(room)
		_raise_the_high_altar(room)
		equal.call(_shining(room), [], "%s: no lamp lights the room next door through the wall" % path.get_file())
		equal.call(_seen(room), [], "%s: none of its pieces shows in the room next door" % path.get_file())
		room.free()


## Where PuzzleSync puts it at night, and as it does.
static func _raise_the_high_altar(room: Node3D) -> void:
	for spot: Node in room.find_children("*", "Marker3D", true, false):
		if spot.is_in_group(&"high_altar_spots"):
			var altar: SpellAltar = ALTAR.instantiate() as SpellAltar
			altar.spell = SPELL
			spot.add_child(altar)
			altar.light_only(room)


## The lamps that no shadow stops and that reach where the next room starts.
static func _shining(room: Node3D) -> Array:
	return room.find_children("*", "Light3D", true, false).filter(func(light: Light3D) -> bool:
		if light.shadow_enabled:
			return false
		for side: int in 4:
			for along: int in range(-8, 9):
				for up: int in 10:
					var there: Vector3 = Vector3(along, up * 0.5, IslandLayout.NEXT_ROOM_M).rotated(Vector3.UP, side * PI * 0.5)
					var ray: Vector3 = light.to_local(room.to_global(there))
					if ray.length() < light.get_param(Light3D.PARAM_RANGE) and (light is OmniLight3D
							or rad_to_deg(ray.angle_to(Vector3.FORWARD)) < light.get_param(Light3D.PARAM_SPOT_ANGLE)):
						return true
		return false).map(room.get_path_to)


static func _seen(room: Node3D) -> Array:
	return room.find_children("*", "MeshInstance3D", true, false).filter(func(piece: MeshInstance3D) -> bool:
		var to_room: Transform3D = room.global_transform.affine_inverse() * piece.global_transform
		return Array(piece.mesh.get_faces()).any(func(point: Vector3) -> bool:
			var there: Vector3 = (to_room * point).abs()
			return maxf(there.x, there.z) > IslandLayout.NEXT_ROOM_M)
	).map(room.get_path_to)
