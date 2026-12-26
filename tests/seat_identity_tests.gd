class_name SeatIdentityTests
extends RefCounted
## The seat number/emblem signs and the two basket slots are palette geometry,
## so they must fold into the merged seat/broom meshes instead of costing a
## draw call each (docs/CONTRACTS.md section 10). Called by tests/run_tests.gd.

const BROOM: PackedScene = preload("res://scenes/vehicles/broom.tscn")
const APPRENTICE: PackedScene = preload(
		"res://assets/models/veh_broom_apprentice.glb")
## One merged mesh per seat, plus its shadow-only twin.
const SEAT_SURFACES: int = 2
## The seat prop budget of docs/CONTRACTS.md section 10.
const SEAT_TRIANGLES: int = 5000

var _equal: Callable


## The arguments of equal are (actual, expected, label).
func run(equal: Callable) -> void:
	_equal = equal
	_test_plates()
	_test_basket()


func _test_plates() -> void:
	var broom: Broom = BROOM.instantiate() as Broom
	for seat_index: int in 4:
		var visual: Node3D = broom.get_node(
				"Seat%d/Visual" % (seat_index + 1)) as Node3D
		for plate_index: int in 4:
			var plate: MeshInstance3D = visual.get_node_or_null(
					"PlateP%d" % (plate_index + 1)) as MeshInstance3D
			_equal.call(plate != null, true,
					"Seat%d carries PlateP%d" % [seat_index + 1, plate_index + 1])
			if plate == null:
				continue
			_equal.call(plate.visible, plate_index == seat_index,
					"Seat%d shows only its own plate (PlateP%d visible=%s)"
					% [seat_index + 1, plate_index + 1, plate.visible])
			_equal.call(_paints(plate), true,
					"PlateP%d is palette paint MeshMerge can fold" % (plate_index + 1))
	broom.group_size = 4
	BroomCrew.place_seats(broom)
	for seat_index: int in 4:
		var seat: Node3D = broom.get_node("Seat%d" % (seat_index + 1)) as Node3D
		_equal.call(seat.visible, true,
				"Seat%d is placed for a group of four" % (seat_index + 1))
		_equal.call(_surfaces(seat), SEAT_SURFACES,
				"Seat%d with its sign draws as one mesh and its shadow (%d surfaces)"
				% [seat_index + 1, _surfaces(seat)])
		_equal.call(_triangles(seat) <= SEAT_TRIANGLES, true,
				"Seat%d stays in the prop budget (%d triangles)"
				% [seat_index + 1, _triangles(seat)])
	broom.group_size = 2
	BroomCrew.place_seats(broom)
	_equal.call(
			[broom.get_node("Seat1").visible, broom.get_node("Seat2").visible,
			broom.get_node("Seat3").visible, broom.get_node("Seat4").visible],
			[true, true, false, false],
			"A group of two keeps seats 1-2 and hides 3-4, signs included")
	broom.free()


func _test_basket() -> void:
	var model: Node3D = APPRENTICE.instantiate() as Node3D
	var basket: MeshInstance3D = model.get_node_or_null("Basket") as MeshInstance3D
	_equal.call(basket != null, true, "The apprentice broom has its Basket mesh")
	if basket != null:
		_equal.call(_paints(basket), true,
				"The slotted basket is palette paint MeshMerge can fold")
		_equal.call(basket.mesh.get_surface_count(), 1,
				"The divider, wells, rings and slot tags add no surface")
	model.free()


## Every surface material is one PlainPaint can stand for.
func _paints(instance: MeshInstance3D) -> bool:
	for surface: int in instance.mesh.get_surface_count():
		var material: BaseMaterial3D = instance.get_active_material(surface) \
				as BaseMaterial3D
		if material == null or not PlainPaint.shows(material):
			return false
	return true


func _surfaces(root: Node) -> int:
	var count: int = 0
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var instance: MeshInstance3D = node as MeshInstance3D
		if instance.visible:
			count += instance.mesh.get_surface_count()
	return count


func _triangles(root: Node) -> int:
	var count: int = 0
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var instance: MeshInstance3D = node as MeshInstance3D
		if not instance.visible or instance.cast_shadow == \
				GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		for surface: int in instance.mesh.get_surface_count():
			var arrays: Array = instance.mesh.surface_get_arrays(surface)
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			count += indices.size() / 3
	return count
