class_name Curtain
extends CanvasLayer
## Covers the menu on the way to an arena, and stays up while the arena loads.
##
## Tree: Curtain (CanvasLayer) > Shade (ColorRect)

const FALL_SEC: float = 0.35

var _fall: Tween = null

@onready var _shade: ColorRect = $Shade


func leave_for(scene_path: String, delay_sec: float) -> void:
	_shade.modulate.a = 0.0
	_shade.show()
	_fall = create_tween()
	_fall.tween_property(_shade, ^"modulate:a", 1.0, FALL_SEC).set_delay(delay_sec)
	await _fall.finished
	# In each frame Godot puts the new scene in and only then runs the tweens. Changing scene
	# right here would draw one frame with none, and the screen would keep that flat grey
	# until the arena is up.
	await get_tree().process_frame
	if _shade.visible:
		get_tree().change_scene_to_file(scene_path)


## Calls the trip off. False when there was none.
func lift() -> bool:
	if not _shade.visible:
		return false
	_fall.kill()
	_shade.hide()
	return true
