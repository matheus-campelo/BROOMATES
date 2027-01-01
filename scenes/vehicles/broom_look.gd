class_name BroomLook
extends Node3D
## How the broom looks: the kit of the model it is now, with the tools that every model
## shares on the mounts of that kit. The basket leans to the side its load weighs on, and
## the anchor comes down while the broom lands.
##
## Tree: Broom > Visual (BroomLook)
##       |- AnchorMesh (prop_broom_anchor.glb) > Anchor, Rope
##       '- Kit (BroomData.make_kit()) > Model > Basket (Node3D) > Rim; WinchMount,
##          HornMount, ShieldMount, AnchorMount

const KIT: StringName = &"Kit"
## The broom itself hardly leans, so the basket leans this many times more.
const LEAN_GAIN: float = 2.5
const MOST_LEAN_RAD: float = 0.3
## The basket gets there as a spring does, this fast (rad/s) and with this share of the
## damping that would stop it from swinging.
const SWING_RATE: float = 9.0
const SWING_DAMPING: float = 0.35
## From the ring of the anchor to the crown that rests on the ground.
const ANCHOR_M: float = 0.46
const ANCHOR_LOWERS_PER_S: float = 5.0

var _basket: Node3D = null
var _lean_rad: float = 0.0
var _swing: float = 0.0
## 0 is pulled in, 1 is on the ground.
var _anchor_out: float = 0.0
var _anchor_line_m: float = 0.0

@onready var _broom: Broom = get_parent() as Broom
@onready var _cargo_anchor: Marker3D = $"../CargoAnchor"
@onready var _ground_ray: RayCast3D = $"../GroundRay"
@onready var _anchor: Node3D = $AnchorMesh
@onready var _anchor_iron: Node3D = $AnchorMesh/Anchor
@onready var _anchor_rope: Node3D = $AnchorMesh/Rope
@onready var _mounted: Dictionary[NodePath, Node3D] = {
	^"Model/WinchMount": $"../Winch" as Node3D,
	^"Model/HornMount": $"../ArcaneHorn" as Node3D,
	^"Model/ShieldMount": $"../BroomShield" as Node3D,
	^"Model/AnchorMount": _anchor,
}


func _ready() -> void:
	process_physics_priority = 1  # the cargo lies where the basket is (BroomCargo, 2)


func wear(model: BroomData) -> void:
	var old: Node = get_node_or_null(NodePath(KIT))
	if old != null:
		remove_child(old)
		old.queue_free()
	var kit: Node3D = model.make_kit()
	kit.name = KIT
	add_child(kit)
	for mount: NodePath in _mounted:
		_mounted[mount].position = (kit.get_node(mount) as Node3D).position
	_basket = kit.get_node(^"Model/Basket") as Node3D
	_lean_basket(0.0)


## The inner corner of the basket's walls at their top, from the middle of its floor.
func get_rim() -> Vector3:
	return (_basket.get_node(^"Rim") as Node3D).position


func _physics_process(delta: float) -> void:
	_lean_basket(delta)
	_lower_anchor(delta)


func _lean_basket(delta: float) -> void:
	var goal: float = clampf(_broom.get_cargo_tilt_rad() * LEAN_GAIN, -MOST_LEAN_RAD, MOST_LEAN_RAD)
	_swing += ((goal - _lean_rad) * SWING_RATE - 2.0 * SWING_DAMPING * _swing) * SWING_RATE * delta
	_lean_rad += _swing * delta
	_basket.rotation.z = _lean_rad
	_cargo_anchor.transform = _basket.transform


func _lower_anchor(delta: float) -> void:
	var is_wanted: bool = _broom.is_anchored() or _broom.is_landing_ready()
	_anchor_out = move_toward(_anchor_out, _broom.get_anchor_progress() if is_wanted else 0.0,
			ANCHOR_LOWERS_PER_S * delta)
	_anchor.visible = _anchor_out > 0.0
	if _ground_ray.is_colliding():
		_anchor_line_m = maxf(
				-_anchor.to_local(_ground_ray.get_collision_point()).y - ANCHOR_M, 0.0)
	_anchor_iron.position.y = -_anchor_line_m * _anchor_out
	# A mesh with no height at all has no normals.
	_anchor_rope.scale.y = maxf(_anchor_line_m * _anchor_out, 0.01)
