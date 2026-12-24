class_name TumbleTilt
extends RefCounted
## Lays a tumbled wizard on its back and stands it up again. Only what is drawn
## turns; the body stays upright.

var _visual: Node3D
var _tween: Tween = null


func _init(visual: Node3D) -> void:
	_visual = visual


func lie_down(duration: float) -> void:
	_restart()
	_tween.tween_property(_visual, ^"rotation:x", deg_to_rad(-82.0), 0.18).set_trans(Tween.TRANS_BACK)
	_tween.tween_property(_visual, ^"rotation:x", deg_to_rad(-72.0), maxf(0.1, duration * 0.25))


func stand_up() -> void:
	_restart()
	_tween.tween_property(_visual, ^"rotation:x", 0.0, 0.22).set_trans(Tween.TRANS_QUAD)


func _restart() -> void:
	if _tween != null:
		_tween.kill()
	_tween = _visual.create_tween()
