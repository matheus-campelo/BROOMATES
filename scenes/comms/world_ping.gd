class_name WorldPing
extends Node3D
## 3D world marker for an accessible ping (M2.13, GDD 3.6). Uses each player's
## geometric shape from WizardPalette so identity never relies on color alone.
##
## Tree: WorldPing (Node3D)
##       |- MarkerRoot (Node3D) > shape meshes built in setup()
##       '- PingLabel (Label3D)

enum Kind { HERE, DANGER, LOOT, HELP, BROOM, SALUTE }

const KIND_COUNT: int = 6
const LIFETIME_S: float = 4.5
const FADE_START_S: float = 3.5
const HEIGHT_OFFSET_M: float = 1.8
const BOB_AMPLITUDE_M: float = 0.14
const BOB_SPEED: float = 3.6
const PULSE_SPEED: float = 5.5
const PULSE_AMOUNT: float = 0.12
const SALUTE_HAT_LIFT_M: float = 0.22
const SALUTE_HAT_SEC: float = 0.18
const SALUTE_META_BASE_Y: StringName = &"salute_base_y"

const LABELS: Array[String] = [
	"Olha aqui!",
	"Perigo!",
	"Loot / Grimório!",
	"Ajuda!",
	"Voltar à vassoura!",
	"Saudação Arcana!",
]

var _age: float = 0.0
var _slot: int = 0
var _kind: int = Kind.HERE
var _base_y: float = 0.0

@onready var _marker_root: Node3D = $MarkerRoot
@onready var _label: Label3D = $PingLabel


static func label_for(kind: int) -> String:
	return LABELS[clampi(kind, 0, KIND_COUNT - 1)]


static func speaker_label(slot: int) -> String:
	var clamped: int = clampi(slot, 0, WizardPalette.VARIANT_COUNT - 1)
	var parts: PackedStringArray = WizardPalette.variant_name(clamped).split(" ")
	if parts.size() >= 2:
		return "%s %s" % [parts[0], parts[1].capitalize()]
	return WizardPalette.variant_name(clamped)


func setup(slot: int, kind: int, world_pos: Vector3) -> void:
	_slot = clampi(slot, 0, WizardPalette.VARIANT_COUNT - 1)
	_kind = clampi(kind, 0, KIND_COUNT - 1)
	position = world_pos + Vector3(0.0, HEIGHT_OFFSET_M, 0.0)
	_base_y = position.y
	if _marker_root == null:
		_marker_root = $MarkerRoot
	if _label == null:
		_label = $PingLabel
	_clear_marker()
	var shape: Node3D = _build_shape(_slot)
	_marker_root.add_child(shape)
	_label.text = "%s: %s" % [speaker_label(_slot), label_for(_kind)]
	_label.modulate = WizardPalette.EMBLEM_CREAM
	_label.outline_modulate = WizardPalette.EMBLEM_OUTLINE


func get_slot() -> int:
	return _slot


func get_kind() -> int:
	return _kind


func get_age() -> float:
	return _age


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFETIME_S:
		queue_free()
		return
	position.y = _base_y + sin(_age * BOB_SPEED) * BOB_AMPLITUDE_M
	var pulse: float = 1.0 + sin(_age * PULSE_SPEED) * PULSE_AMOUNT
	_marker_root.scale = Vector3.ONE * pulse
	_marker_root.rotation.y += delta * 1.6
	if _age > FADE_START_S:
		var fade: float = clampf(1.0 - (_age - FADE_START_S) / (LIFETIME_S - FADE_START_S),
				0.0, 1.0)
		_label.modulate.a = fade
		_label.outline_modulate.a = fade


## Lifts the hat visually for the Arcane Salute without touching rigidbody/physics.
static func play_salute_hat(wizard: Node3D) -> void:
	if wizard == null or not is_instance_valid(wizard):
		return
	var visual: Node = wizard.get_node_or_null(^"VisualRoot")
	if visual == null:
		return
	var hat: Node3D = visual.find_child("hat", true, false) as Node3D
	if hat == null or not hat.visible:
		return
	var base_y: float = float(hat.get_meta(SALUTE_META_BASE_Y, hat.position.y))
	if not hat.has_meta(SALUTE_META_BASE_Y):
		hat.set_meta(SALUTE_META_BASE_Y, base_y)
	var tween: Tween = hat.create_tween()
	tween.tween_property(hat, "position:y", base_y + SALUTE_HAT_LIFT_M, SALUTE_HAT_SEC)
	tween.tween_property(hat, "position:y", base_y, SALUTE_HAT_SEC)


func _clear_marker() -> void:
	for child: Node in _marker_root.get_children():
		child.queue_free()


func _build_shape(slot: int) -> Node3D:
	var holder: Node3D = Node3D.new()
	holder.name = "Shape%d" % slot
	var color: Color = WizardPalette.variant_color(slot)
	var outline: MeshInstance3D = _make_geom(slot, WizardPalette.EMBLEM_OUTLINE, 0.0)
	outline.name = "Outline"
	outline.scale = Vector3(1.18, 1.18, 1.18)
	holder.add_child(outline)
	var core: MeshInstance3D = _make_geom(slot, color, 0.01)
	core.name = "Core"
	holder.add_child(core)
	return holder


func _make_geom(slot: int, color: Color, z_offset: float) -> MeshInstance3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.78
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.no_depth_test = true
	var mesh: Mesh = null
	var rot: Vector3 = Vector3.ZERO
	match slot:
		0:
			var cyl: CylinderMesh = CylinderMesh.new()
			cyl.top_radius = 0.24
			cyl.bottom_radius = 0.24
			cyl.height = 0.08
			cyl.radial_segments = 16
			cyl.rings = 1
			mesh = cyl
			rot = Vector3(90.0, 0.0, 0.0)
		1:
			var prism: PrismMesh = PrismMesh.new()
			prism.size = Vector3(0.52, 0.48, 0.08)
			prism.left_to_right = 0.5
			mesh = prism
		2:
			var diamond: BoxMesh = BoxMesh.new()
			diamond.size = Vector3(0.36, 0.36, 0.08)
			mesh = diamond
			rot = Vector3(0.0, 0.0, 45.0)
		_:
			var square: BoxMesh = BoxMesh.new()
			square.size = Vector3(0.40, 0.40, 0.08)
			mesh = square
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.rotation_degrees = rot
	instance.position = Vector3(0.0, 0.0, z_offset)
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return instance
