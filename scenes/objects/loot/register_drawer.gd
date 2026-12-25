class_name RegisterDrawer
extends ItemUse
## The golden register rattles while somebody walks with it, and the inspector hears that
## (GDD 3.5): standing still keeps it quiet. Every computer measures the walk by itself.
##
## Tree: Use (this) > Drawer (Node3D > MeshInstance3D)

const RATTLE_EVERY_M: float = 1.6
const OPEN_M: float = 0.16

var _walked_m: float = 0.0
var _last_at: Vector3 = Vector3.ZERO

@onready var _drawer: Node3D = $Drawer


func _physics_process(_delta: float) -> void:
	_walked_m += body.global_position.distance_to(_last_at)
	_last_at = body.global_position
	if body.holder == 0:
		_walked_m = 0.0
	elif _walked_m >= RATTLE_EVERY_M:
		_walked_m = 0.0
		_rattle()


func _rattle() -> void:
	_audio.play_at(start_sfx, global_position)
	if multiplayer.is_server():
		noise_made.emit(data.noise_on_carry)
	var slide: Tween = create_tween()
	slide.tween_property(_drawer, ^"position:z", OPEN_M, 0.08).set_ease(Tween.EASE_OUT)
	slide.tween_property(_drawer, ^"position:z", 0.0, 0.22).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
