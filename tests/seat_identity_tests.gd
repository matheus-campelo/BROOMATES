class_name SeatIdentityTests
extends RefCounted
## Each seat shows its own sign, and whoever sits there can read it. Called by
## tests/run_tests.gd with a fresh game_world.tscn.
## Intent: pull request 129 (a colour, a number and an emblem for each seat, at no draw
## call) and docs/progress/m4.md M4.2b (the rider reads the sign of their own seat).

const BROOM: PackedScene = preload("res://scenes/vehicles/broom.tscn")
const SEAT_MODEL: PackedScene = preload("res://assets/models/prop_broom_seat.glb")
const WIZARD: PackedScene = preload("res://scenes/player/wizard_player.tscn")
const SEATS: int = 4
## One merged mesh per seat, plus its shadow-only twin.
const SEAT_SURFACES: int = 2
## The camera takes about a second to reach its flight framing.
const SETTLE_TICKS: int = 130
## The number is what stands out the most from a sign: its points are this close to the front.
const NUMBER_DEPTH_M: float = 0.006

var _equal: Callable


## The arguments of equal are (actual, expected, label).
func run(tree: SceneTree, world: Node3D, equal: Callable) -> void:
	_equal = equal
	_test_plates()
	await _test_reading(tree, world)


func _test_plates() -> void:
	var model: Node = SEAT_MODEL.instantiate()
	var triangles: int = BroomLookTests.triangles(model)
	_equal.call(triangles <= MeshMerge.PROP_TRIANGLES, true,
			"The seat and its four signs are within the prop budget (%d triangles)" % triangles)
	model.free()
	var broom: Broom = BROOM.instantiate() as Broom
	for seat: int in SEATS:
		var shown: Array[String] = []
		for plate: Node in broom.get_node("Seat%d/Visual" % (seat + 1)).get_children():
			if plate.name.begins_with("Plate") and (plate as Node3D).visible:
				shown.append(String(plate.name))
		_equal.call(shown, ["PlateP%d" % (seat + 1)] as Array[String],
				"Seat%d shows only its own sign" % (seat + 1))
	broom.group_size = SEATS
	BroomCrew.place_seats(broom)
	for seat: int in SEATS:
		_equal.call(_surfaces(broom.get_node("Seat%d" % (seat + 1))), SEAT_SURFACES,
				"Seat%d with its sign draws as one mesh and its shadow" % (seat + 1))
	broom.free()


func _test_reading(tree: SceneTree, world: Node3D) -> void:
	var broom: Broom = world.get_node(^"Broom") as Broom
	var crew: Array[WizardPlayer] = _seat_four(world, broom)
	for tick: int in SETTLE_TICKS:
		await tree.physics_frame
	var riders: PackedVector3Array = []
	for rider: WizardPlayer in crew:
		riders.append_array(_posed_faces(rider))
	for model: BroomData in BroomLookTests.MODELS:
		broom.wear(model)
		var faces: PackedVector3Array = riders.duplicate()
		for piece: MeshInstance3D in _drawn(broom):
			faces.append_array(piece.global_transform * piece.mesh.get_faces())
		var solid: TriangleMesh = TriangleMesh.new()
		solid.create_from_faces(faces)
		var read: Array[float] = []
		for seat: int in SEATS:
			var eye: Camera3D = crew[seat].get_node(^"CameraRig/SpringArm3D/Camera3D") as Camera3D
			read.append(_share_in_sight(eye.global_position, broom.get_seat_marker(seat), seat, solid))
		_equal.call(read, [1.0, 1.0, 1.0, 1.0] as Array[float],
				"On the %s all four riders see the whole number of their own seat" % model.id)


## Each rider with the camera that is theirs on their own computer.
func _seat_four(world: Node3D, broom: Broom) -> Array[WizardPlayer]:
	var crew: Array[WizardPlayer] = [world.get_node(^"WizardPlayer") as WizardPlayer,
			world.get_node(^"WizardPlayerP2") as WizardPlayer]
	for variant: int in range(crew.size(), SEATS):
		var guest: WizardPlayer = WIZARD.instantiate() as WizardPlayer
		guest.color_variant = variant
		guest.accepts_local_input = false
		world.add_child(guest)
		crew.append(guest)
	broom.set_group_size(SEATS)
	for seat: int in SEATS:
		crew[seat].owns_presentation = true
		crew[seat].get_node(^"CameraRig").set_process(true)
		(crew[seat].get_node(^"SeatController") as SeatController).sit(
				broom, broom.claim_seat(crew[seat], seat))
	return crew


func _share_in_sight(eye: Vector3, seat: Node3D, index: int, solid: TriangleMesh) -> float:
	var model: Node = SEAT_MODEL.instantiate()
	var sign_mesh: Mesh = (model.get_node("PlateP%d" % (index + 1)) as MeshInstance3D).mesh
	var front: float = sign_mesh.get_aabb().end.z - NUMBER_DEPTH_M
	var total: int = 0
	var seen: int = 0
	for point: Vector3 in sign_mesh.get_faces():
		if point.z < front:
			continue
		total += 1
		var before: Vector3 = seat.global_transform * (point + Vector3(0.0, 0.0, NUMBER_DEPTH_M))
		if solid.intersect_segment(eye, before).is_empty():
			seen += 1
	model.free()
	return float(seen) / total


## What a wizard looks like in the pose they are in, in the world.
func _posed_faces(wizard: WizardPlayer) -> PackedVector3Array:
	var skeleton: Skeleton3D = (wizard.get_node(^"VisualRoot") as WizardVisual).get_skeleton()
	var faces: PackedVector3Array = []
	for piece: MeshInstance3D in _drawn(wizard):
		if piece.skin == null:
			faces.append_array(piece.global_transform * piece.mesh.get_faces())
			continue
		var points: PackedVector3Array = skeleton.global_transform \
				* MeshBendTests.bent_points(skeleton, [piece])
		var start: int = 0
		for surface: int in piece.mesh.get_surface_count():
			var arrays: Array = piece.mesh.surface_get_arrays(surface)
			for index: int in arrays[Mesh.ARRAY_INDEX]:
				faces.append(points[start + index])
			start += (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	return faces


func _drawn(root: Node) -> Array[MeshInstance3D]:
	var pieces: Array[MeshInstance3D] = []
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var piece: MeshInstance3D = node as MeshInstance3D
		if piece.is_visible_in_tree() and piece.cast_shadow \
				!= GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			pieces.append(piece)
	return pieces


func _surfaces(root: Node) -> int:
	var count: int = 0
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		if (node as MeshInstance3D).visible:
			count += (node as MeshInstance3D).mesh.get_surface_count()
	return count
