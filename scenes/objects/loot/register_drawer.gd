class_name RegisterDrawer
extends ItemUse
## The golden register rattles while somebody walks with it, and the inspector hears that
## (GDD 3.5): standing still keeps it quiet. Every computer measures the walk by itself.
##
## Tree: Use (this) > Drawer (Node3D > MeshInstance3D)

const RATTLE_EVERY_M: float = 1.6
const OPEN_M: float = 0.16

var _walked_m: float = 0.0
## Where its carrier was, or INF while nobody carries it.
var _last_at: Vector3 = Vector3.INF

@onready var _drawer: Node3D = $Drawer


## It counts the steps of whoever carries it: the way up from the floor is not a walk.
func _physics_process(_delta: float) -> void:
	var hands: CarryHands = CarryHands.on(body)
	if hands == null:
		_walked_m = 0.0
		_last_at = Vector3.INF
		return
	var step_m: float = _last_at.distance_to(hands.global_position) if _last_at.is_finite() else 0.0
	# A longer one is no step: the host put them there (CONTRACTS 7.9), which a guest's
	# computer can show after they picked the register up.
	if step_m < RATTLE_EVERY_M:
		_walked_m += step_m
	_last_at = hands.global_position
	if _walked_m >= RATTLE_EVERY_M:
		_walked_m = 0.0
		_rattle()


func _rattle() -> void:
	_audio.play_at(start_sfx, global_position)
	if multiplayer.is_server():
		noise_made.emit(data.noise_on_carry)
	var slide: Tween = create_tween()
	slide.tween_property(_drawer, ^"position:z", OPEN_M, 0.08).set_ease(Tween.EASE_OUT)
	slide.tween_property(_drawer, ^"position:z", 0.0, 0.22).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
