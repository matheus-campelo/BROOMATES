class_name AimRing
extends Node3D
## The ring around what this computer's player would hit right now. Whoever has one says
## what that is every tick.
##
## Tree: AimRing (Node3D, top level) > Ring, TickN, TickS, TickE, TickW (MeshInstance3D)

const TURNS_PER_S: float = 0.35
const PULSE: float = 0.08
const PULSE_RAD_PER_S: float = 7.0

@export var material: Material

var camera: Camera3D = null
var target: PhysicsBody3D = null:
	set(value):
		target = value
		visible = has_target()

var _turn: float = 0.0


func _ready() -> void:
	for mesh: Node in find_children("*", "MeshInstance3D", false):
		(mesh as MeshInstance3D).material_override = material


func has_target() -> bool:
	return is_instance_valid(target)


func _process(delta: float) -> void:
	if not has_target():
		return
	_turn += TAU * TURNS_PER_S * delta
	var pulse: float = 1.0 + PULSE * sin(Time.get_ticks_msec() * 0.001 * PULSE_RAD_PER_S)
	global_transform = Transform3D(camera.global_basis * Basis(Vector3.BACK, _turn).scaled(
			Vector3.ONE * pulse), _mark_of(target))


## A wizard's feet are its origin, and a crate's middle.
static func middle_of(body: Node3D) -> Vector3:
	return body.global_position + (Vector3.UP if body is CharacterBody3D else Vector3.ZERO)


## Where on it the ring goes.
func _mark_of(body: PhysicsBody3D) -> Vector3:
	return middle_of(body)
