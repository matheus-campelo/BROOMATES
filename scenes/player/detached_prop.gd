class_name DetachedProp
extends RigidBody3D
## Acessorio desprendivel (chapeu ou barba) ejetado no tombo do mago.
##
## Vive na layer 5 (`detached_props`) e colide apenas com layer 1 (`world_static`),
## quicando no cenario sem travar magos nem vassoura (docs/CONTRACTS.md §1).

signal collected(prop_slot: StringName)

@export var slot: StringName = &"hat"
@export var pickup_delay: float = 0.35

var _age: float = 0.0
var _collected: bool = false

@onready var _visual_pivot: Node3D = $VisualPivot


func _ready() -> void:
	if not is_in_group(&"detached_cosmetic"):
		add_to_group(&"detached_cosmetic")


func _physics_process(delta: float) -> void:
	_age += delta


func setup(
	prop_slot: StringName,
	visual_template: Node3D,
	launch_velocity: Vector3,
	spin_velocity: Vector3,
	collision_radius: float = 0.22
) -> void:
	slot = prop_slot
	_age = 0.0
	_collected = false
	# Esfera por slot (aba do chapeu >> greybox) sem vazar p/ outros props.
	var shape_node: CollisionShape3D = get_node("CollisionShape3D") as CollisionShape3D
	var sphere: SphereShape3D = (shape_node.shape as SphereShape3D).duplicate() as SphereShape3D
	sphere.radius = collision_radius
	shape_node.shape = sphere

	var pivot: Node3D = _visual_pivot if _visual_pivot != null else get_node("VisualPivot") as Node3D
	for child: Node in pivot.get_children():
		child.queue_free()

	if visual_template != null:
		var duplicated: Node = visual_template.duplicate()
		var copy: Node3D = duplicated as Node3D
		if copy != null:
			copy.position = Vector3.ZERO
			copy.rotation = Vector3.ZERO
			copy.scale = Vector3.ONE
			copy.visible = true
			pivot.add_child(copy)

	linear_velocity = launch_velocity
	angular_velocity = spin_velocity


func can_be_collected() -> bool:
	return (not _collected) and (_age >= pickup_delay)


func collect() -> StringName:
	if _collected:
		return slot
	_collected = true
	collected.emit(slot)
	queue_free()
	return slot
