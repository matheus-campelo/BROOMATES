class_name SquashStretch
extends Node
## Elastic squash & stretch attached dynamically to VisualRoot (M2.7d).
## Never modifies CollisionShape3D or wizard_player.gd.

const JUMP_SCALE: Vector3 = Vector3(0.88, 1.14, 0.88)
const MAX_LAND_SCALE: Vector3 = Vector3(1.18, 0.82, 1.18)
const FULL_LAND_SPEED: float = 10.0
const RETURN_SPEED: float = 14.0  # settles to Vector3.ONE in ~0.22s

var _target: Node3D = null
var _current: Vector3 = Vector3.ONE


static func attach_to(wizard: Node3D) -> SquashStretch:
	if wizard == null:
		return null
	var visual: Node3D = wizard.get_node_or_null(^"VisualRoot") as Node3D
	if visual == null:
		return null
	var existing: SquashStretch = visual.get_node_or_null(^"SquashStretch") as SquashStretch
	if existing != null:
		return existing
	var squash: SquashStretch = SquashStretch.new()
	squash.name = "SquashStretch"
	squash._target = visual
	visual.add_child(squash)
	return squash


func trigger_jump() -> void:
	_apply(JUMP_SCALE)


func trigger_land(fall_speed: float) -> void:
	var weight: float = clampf(fall_speed / FULL_LAND_SPEED, 0.25, 1.0)
	_apply(Vector3.ONE.lerp(MAX_LAND_SCALE, weight))


func reset() -> void:
	_apply(Vector3.ONE)


func get_current_scale() -> Vector3:
	return _current


func _process(delta: float) -> void:
	if _target == null or not is_instance_valid(_target):
		set_process(false)
		return
	var blend: float = clampf(RETURN_SPEED * delta, 0.0, 1.0)
	_current = _current.lerp(Vector3.ONE, blend)
	if _current.distance_to(Vector3.ONE) < 0.002:
		_current = Vector3.ONE
		set_process(false)
	_target.scale = _current


func _apply(scale_value: Vector3) -> void:
	_current = scale_value
	if _target != null and is_instance_valid(_target):
		_target.scale = _current
	set_process(_current != Vector3.ONE)
