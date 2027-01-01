class_name Curtain
extends CanvasLayer
## Covers the menu on the way to an arena, and stays up while the arena loads.
##
## Tree: Curtain (CanvasLayer) > Shade (ColorRect)

const FALL_SEC: float = 0.35
const PIECE_MSEC: int = 50

var _fall: Tween = null

@onready var _shade: ColorRect = $Shade


func leave_for(scene_path: String, delay_sec: float, modules: Array[String]) -> void:
	_shade.modulate.a = 0.0
	_shade.show()
	_fall = create_tween()
	_fall.tween_property(_shade, ^"modulate:a", 1.0, FALL_SEC).set_delay(delay_sec)
	await _fall.finished
	# In each frame Godot puts the new scene in and only then runs the tweens. Changing scene
	# right here would draw one frame with none, and the screen would keep that flat grey
	# until the arena is up.
	await get_tree().process_frame
	# In pieces, with frames between them: a game that stops to load it all at once answers
	# nobody meanwhile, and 5 s of that end its connection (CONTRACTS 7.1).
	var pieces: Array[Resource] = []
	var since: int = Time.get_ticks_msec()
	for piece: String in Array(ResourceLoader.get_dependencies(scene_path)) + modules:
		if not _shade.visible:
			return
		pieces.append(load(piece.get_slice("::", piece.get_slice_count("::") - 1)))
		if Time.get_ticks_msec() - since > PIECE_MSEC:
			await get_tree().process_frame
			since = Time.get_ticks_msec()
	var arena: Node = await _make_ahead(scene_path)
	if arena == null:
		return
	if _shade.visible:
		get_tree().scene_changed.connect(IslandBuilder.discard, CONNECT_ONE_SHOT)
		# Kept until it is up: it asks for its modules only when it builds the island.
		get_tree().scene_changed.connect(pieces.clear, CONNECT_ONE_SHOT)
		get_tree().change_scene_to_node(arena)
	else:
		arena.free()


## Calls the trip off. False when there was none.
func lift() -> bool:
	if not _shade.visible:
		return false
	_fall.kill()
	_shade.hide()
	IslandBuilder.discard()
	return true


## Building the island and drawing it for the first time, all in one frame, took 3.8 s on a fast
## computer, most of the 5 s that end a connection. So each module is made in a frame of its own,
## and what it and the arena show is drawn here first, behind the shade, which makes the driver
## compile for it before the arena is up. Answers the arena to change to, or null when the trip
## was called off. The arena comes last and is the one that is entered: one that is thrown away
## without ever being ready leaves behind the nodes that its scripts made.
func _make_ahead(scene_path: String) -> Node:
	for mod_id: StringName in IslandLayout.MODULE_SCENES:
		if not _shade.visible:
			return null
		IslandBuilder.ready_made[mod_id] = IslandBuilder.make(mod_id)
		await _draw_ahead(IslandBuilder.ready_made[mod_id])
	if not _shade.visible:
		return null
	var arena: Node = (load(scene_path) as PackedScene).instantiate()
	await _draw_ahead(arena)
	return arena


## Copies of the meshes alone: the piece itself stays out of the tree, so that it is ready
## only once, in the arena.
func _draw_ahead(piece: Node) -> void:
	var shown: Node3D = Node3D.new()
	for found: Node in piece.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = found as MeshInstance3D
		var copy: MeshInstance3D = MeshInstance3D.new()
		copy.mesh = mesh.mesh
		copy.material_override = mesh.material_override
		copy.material_overlay = mesh.material_overlay
		copy.cast_shadow = mesh.cast_shadow
		for surface: int in mesh.get_surface_override_material_count():
			copy.set_surface_override_material(surface, mesh.get_surface_override_material(surface))
		shown.add_child(copy)
	add_child(shown)
	await get_tree().process_frame
	shown.queue_free()
