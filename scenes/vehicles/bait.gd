class_name Bait
extends RigidBody3D
## The throwable bait (GDD 3.2): a wind-up rubber hen that lands, hops about and
## squawks until the spring runs out. The host simulates it; on a guest's computer
## BodyMirror moves it and show_hops makes it hop.
##
## Tree: Bait (RigidBody3D, no layer, mask world_static)
##       |- CollisionShape3D
##       '- Visual (Node3D) > meshes, Key (Node3D) > meshes

signal squawked
signal ran_down

const HOP_EVERY_S: float = 0.9
const HOP_UP: float = 3.4
const HOP_ASIDE: float = 1.1
const KEY_TURNS_PER_S: float = 1.4
const SQUASH_S: float = 0.12

var _life_s: float = 0.0
var _until_hop_s: float = HOP_EVERY_S
var _hops: int = 0

@onready var _visual: Node3D = $Visual
@onready var _key: Node3D = $Visual/Key


## On the host, once it is in the tree.
func throw(from: Vector3, speed: Vector3, life_s: float) -> void:
	_life_s = life_s
	global_position = from
	rotation.y = atan2(-speed.x, -speed.z)
	linear_velocity = speed


## One byte is enough to notice a new one.
func get_hops() -> int:
	return _hops % 256


func show_hops(hops: int) -> void:
	if hops != _hops:
		_hops = hops
		_squawk()


func _process(delta: float) -> void:
	_key.rotate_object_local(Vector3.BACK, TAU * KEY_TURNS_PER_S * delta)


func _physics_process(delta: float) -> void:
	if freeze:
		return
	_life_s -= delta
	if _life_s <= 0.0 or global_position.y < GreyboxArena.KILL_Y:
		ran_down.emit()
		queue_free()
		return
	_until_hop_s -= delta
	if _until_hop_s <= 0.0:
		_until_hop_s = HOP_EVERY_S
		_hop()


func _hop() -> void:
	# A golden-angle turn each time: it wanders, and never twice the same way.
	rotation.y += deg_to_rad(137.5)
	if linear_velocity.y < 1.0:
		linear_velocity = Vector3.UP * HOP_UP - global_basis.z * HOP_ASIDE
	_hops += 1
	_squawk()


func _squawk() -> void:
	var tween: Tween = create_tween()
	tween.tween_property(_visual, ^"scale", Vector3(1.25, 0.65, 1.25), SQUASH_S)
	tween.tween_property(_visual, ^"scale", Vector3(0.85, 1.25, 0.85), SQUASH_S)
	tween.tween_property(_visual, ^"scale", Vector3.ONE, SQUASH_S)
	squawked.emit()
