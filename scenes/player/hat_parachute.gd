class_name HatParachute
extends Node3D
## The hat of a falling wizard, blown up into a parachute (GDD 3.2): a big copy of the
## one they wear, in their colour, that opens above the head on four cords. RescueSync
## opens and closes it on every computer.
##
## Tree: WizardPlayer or RemoteWizard > HatParachute (Node3D, hat_parachute.tscn)
##       |- Canopy (Node3D) > a copy of the hat
##       '- Cords (Node3D) > four MeshInstance3D

const OPEN_SEC: float = 0.45
const CLOSE_SEC: float = 0.15
const HAT_SCALE: float = 1.9
const CLOSED_SCALE: float = 0.3
const SWAY_RAD: float = 0.09
const SWAY_RAD_PER_S: float = 2.6
const CORD_FROM: Vector3 = Vector3(0.2, 1.15, 0.12)
## Each cord is tied to the point of the hat nearest to this one: every hat has another brim.
const CORD_TO: Vector3 = Vector3(0.72, 2.32, 0.66)

var _is_open: bool = false
var _tween: Tween = null

@onready var _canopy: Node3D = $Canopy
@onready var _cords: Node3D = $Cords
@onready var _visual: WizardVisual = $"../VisualRoot"
@onready var _cosmetics: WizardCosmetics = $"../WizardCosmetics"


static func of(wizard: Node) -> HatParachute:
	return wizard.get_node(^"HatParachute") as HatParachute


func _ready() -> void:
	visible = false


func _process(_delta: float) -> void:
	if visible:
		rotation.z = SWAY_RAD * sin(Time.get_ticks_msec() * 0.001 * SWAY_RAD_PER_S)


func is_open() -> bool:
	return _is_open


func set_open(open: bool) -> void:
	if open == _is_open:
		return
	_is_open = open
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	if open:
		_unpack()
		_tween.tween_property(self, ^"scale", Vector3.ONE, OPEN_SEC).from(
				Vector3.ONE * CLOSED_SCALE).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		return
	_tween.tween_property(self, ^"scale", Vector3.ONE * CLOSED_SCALE, CLOSE_SEC)
	_tween.tween_callback(hide)
	_visual.set_cosmetic_visible(WizardCosmetics.SLOT_HAT,
			not _cosmetics.is_detached(WizardCosmetics.SLOT_HAT))


## The colour of a hat is the player's, who may have changed it since the last fall.
func _unpack() -> void:
	for old: Node in _canopy.get_children():
		old.queue_free()
	var hat: Node3D = _visual.get_cosmetic_template(WizardCosmetics.SLOT_HAT).duplicate()
	hat.visible = true
	hat.scale = Vector3.ONE * HAT_SCALE
	_canopy.add_child(hat)
	_tie_cords(hat)
	_visual.set_cosmetic_visible(WizardCosmetics.SLOT_HAT, false)
	visible = true


func _tie_cords(hat: Node3D) -> void:
	var points: PackedVector3Array = []
	for part: MeshInstance3D in hat.find_children("*", "MeshInstance3D", true, false):
		var shaped: Mesh = part.mesh if part.get_blend_shape_count() == 0 \
				else part.bake_mesh_from_current_blend_shape_mix()
		points.append_array(global_transform.affine_inverse() * part.global_transform * shaped.get_faces())
	for cord: MeshInstance3D in _cords.get_children():
		var side: Vector3 = Vector3(signf(cord.position.x), 1.0, signf(cord.position.z))
		var corner: Vector3 = CORD_TO * side
		var tied: Vector3 = points[0]
		for point: Vector3 in points:
			if corner.distance_squared_to(point) < corner.distance_squared_to(tied):
				tied = point
		var from: Vector3 = CORD_FROM * side
		var way: Vector3 = tied - from
		cord.transform = Transform3D(Basis(Quaternion(Vector3.UP, way.normalized()))
				.scaled_local(Vector3(1.0, way.length(), 1.0)), from + way * 0.5)
