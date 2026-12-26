class_name Conveyor
extends StaticBody3D
## Carries whatever stands on it along its -Z, faster than anybody walks (GDD 5.2), and
## never stops: its arrows run the way it goes. Whoever sprints gets up it. Physics carries
## what each computer moves: its own wizards and every hat it shows, and on the host the rest.
##
## Tree: Conveyor (StaticBody3D, layers world_static, trap_hazard and vision_occluder)
##       |- CollisionShape3D (with a ramp at both ends), Visual (trap_conveyor.glb)
##       |- Belt (MeshInstance3D, trap_conveyor_belt.tres, over the still belt of the model)
##       '- NoWayForEnemies (NavigationObstacle3D, longer than the belt, which throws
##          back whoever touches a ramp)

const SPEED: float = 6.5
const SHOW_M: float = 60.0


func _ready() -> void:
	MeshMerge.merge($Visual as Node3D, [], SHOW_M)
	set_notify_transform(true)
	_turn_belt()
	(get_node(^"/root/AudioManager") as AudioManagerNode).player_on(&"conveyor_hum", self).play()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		_turn_belt()


## Physics wants to know which way in the world.
func _turn_belt() -> void:
	constant_linear_velocity = -global_basis.z * SPEED
