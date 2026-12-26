class_name DebrisField
extends MultiMeshInstance3D
## What broke off the islands floats beside the way and turns slowly (GDD 4.3). The broom
## that hits a piece is rocked, and faster it costs the hats, as with any other wall
## (BroomImpact). All the pieces are one draw call.
##
## Tree: Crossing > DebrisField (this) > AnimatableBody3D (layer trap_hazard, made here),
##       one for each piece

const MODEL: PackedScene = preload("res://assets/models/crossing_floating_debris.glb")
const HAZARD_LAYER_BIT: int = 1 << 6
## The box that a hull meets, next to the one around the whole model: signs and roots stick
## out of the rock.
const SOLID_SHARE: float = 0.8

var _starts: Array[Transform3D] = []
var _sizes: PackedFloat32Array = []
var _bodies: Array[AnimatableBody3D] = []


func _ready() -> void:
	var model: Node3D = MODEL.instantiate() as Node3D
	MeshMerge.merge(model)
	# Its shadow would fall into the abyss, where nobody sees it.
	var look: MeshInstance3D = model.get_child(0) as MeshInstance3D
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = look.mesh
	material_override = look.material_override
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	model.free()


func lay(starts: Array[Transform3D], sizes: PackedFloat32Array) -> void:
	for body: AnimatableBody3D in _bodies:
		body.free()
	_bodies.clear()
	_starts = starts
	_sizes = sizes
	multimesh.instance_count = starts.size()
	for index: int in starts.size():
		var solid: CollisionShape3D = CollisionShape3D.new()
		var box: BoxShape3D = BoxShape3D.new()
		box.size = multimesh.mesh.get_aabb().size * SOLID_SHARE * sizes[index]
		solid.shape = box
		var body: AnimatableBody3D = AnimatableBody3D.new()
		body.name = "Debris%d" % (index + 1)
		body.collision_layer = HAZARD_LAYER_BIT
		body.collision_mask = 0
		body.add_child(solid)
		# Before it enters: a body that appears here, over the pad, and is only then moved
		# sweeps the broom off it.
		body.transform = starts[index]
		add_child(body)
		_bodies.append(body)


## Each piece around its own middle, one this way and the next the other way.
func turn(angle: float) -> void:
	var middle: Vector3 = multimesh.mesh.get_aabb().get_center()
	for index: int in _bodies.size():
		var place: Transform3D = _starts[index].rotated_local(
				Vector3.UP, angle if index % 2 == 0 else -angle)
		_bodies[index].transform = place
		multimesh.set_instance_transform(index,
				place.scaled_local(Vector3.ONE * _sizes[index]).translated_local(-middle))
