class_name WinchSight
extends Node3D
## The ring around what the hook would catch right now, on the screen of whoever has
## the winch. BroomSync says whose screen this is; without that it never shows.
##
## Tree: Winch > WinchSight (Node3D, top level) > Ring (Node3D) > meshes

const TURNS_PER_S: float = 0.35
const PULSE: float = 0.08
const PULSE_RAD_PER_S: float = 7.0

var _seat: SeatController = null
var _camera: Camera3D = null
var _target: PhysicsBody3D = null

@onready var _winch: Winch = get_parent() as Winch
@onready var _ring: Node3D = $Ring


func _ready() -> void:
	set_physics_process(false)
	set_process(false)


func watch(seat: SeatController, camera: Camera3D) -> void:
	_seat = seat
	_camera = camera
	set_physics_process(true)
	set_process(true)


func has_target() -> bool:
	return is_instance_valid(_target)


func _physics_process(_delta: float) -> void:
	_target = null
	if _seat.is_seated() and _winch.get_state() == Winch.State.STOWED \
			and _seat.get_broom().get_crew().can_use(_seat.get_parent(), &"winch"):
		_target = _winch.find_target(
				Winch.eye_of(_seat.get_parent() as Node3D), -_camera.global_basis.z)
	visible = has_target()


func _process(delta: float) -> void:
	if not has_target():
		return
	var at: Vector3 = WinchAim.hook_point(_target)
	global_transform = Transform3D(_camera.global_basis, at)
	_ring.rotation.z += TAU * TURNS_PER_S * delta
	_ring.scale = Vector3.ONE * (1.0 + PULSE * sin(
			Time.get_ticks_msec() * 0.001 * PULSE_RAD_PER_S))
