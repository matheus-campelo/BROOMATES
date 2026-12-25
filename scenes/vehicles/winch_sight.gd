class_name WinchSight
extends AimRing
## The ring around what the hook would catch right now, on the screen of whoever has
## the winch. BroomSync says whose screen this is; without that it never shows.
##
## Tree: Winch > WinchSight (aim_ring.tscn)

var _seat: SeatController = null

@onready var _winch: Winch = get_parent() as Winch


func _ready() -> void:
	super()
	set_physics_process(false)


func watch(seat: SeatController, screen: Camera3D) -> void:
	_seat = seat
	camera = screen
	set_physics_process(true)


func _physics_process(_delta: float) -> void:
	target = null
	if _seat.is_seated() and _winch.get_state() == Winch.State.STOWED \
			and _seat.get_broom().get_crew().can_use(_seat.get_parent(), &"winch"):
		target = _winch.find_target(
				Winch.eye_of(_seat.get_parent() as Node3D), -camera.global_basis.z)


func _mark_of(body: PhysicsBody3D) -> Vector3:
	return WinchAim.hook_point(body)
