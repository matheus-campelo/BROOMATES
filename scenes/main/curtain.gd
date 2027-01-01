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
	if _shade.visible:
		# Kept until it is up: it asks for its modules only when it builds the island.
		get_tree().scene_changed.connect(pieces.clear, CONNECT_ONE_SHOT)
		get_tree().change_scene_to_file(scene_path)


## Calls the trip off. False when there was none.
func lift() -> bool:
	if not _shade.visible:
		return false
	_fall.kill()
	_shade.hide()
	return true
