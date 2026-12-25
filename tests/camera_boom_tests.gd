class_name CameraBoomTests
extends RefCounted
## The camera never enters the wizard: in the first picture of an arena, with the back to walls low and tall, and
## while the crewed broom passes under the arch. Under the ramp it stays below the
## slab, with the wizard in sight. Called by tests/run_tests.gd.

## Spots with the wizard's back touching the wall, facing -Z like the camera.
const WALL_SPOTS: Dictionary[String, Vector3] = {
	"perimeter wall": Vector3(-1.1, 0.05, 19.2),
	"arch pillar": Vector3(-2.95, 0.05, -6.3),
	"lookout platform": Vector3(-15.4, 0.05, 11.0),
}
const RAMP_SPOTS: Array[Vector3] = [
	Vector3(8.5, 0.05, 3.0), Vector3(8.5, 0.05, 5.0), Vector3(8.5, 0.05, 7.0)]
const PITCHES: Array[float] = [-0.22, 0.35, -0.9]
## Broom heights that fit under the arch while a hat or shoulder meets its beam.
const ARCH_HEIGHTS: Array[float] = [2.4, 3.0, 3.5]
const ARCH_PITCHES: Array[float] = [-0.22, 0.3]
const ARCH_FROM_Z: float = -4.5
const ARCH_TO_Z: float = -10.0
## From the head anchor to the camera; the hat tip is 0.83 m above that anchor.
const ARCH_CLEARANCE_M: float = 0.9
const FLIGHT_STEP_M: float = 0.1

var passed: int = 0
var failed: int = 0
var _tree: SceneTree = null
var _p1: WizardPlayer = null
var _rig: ThirdPersonCamera = null
var _camera: Camera3D = null


func run(tree: SceneTree, world: Node3D) -> void:
	_tree = tree
	_p1 = world.get_node(^"WizardPlayer") as WizardPlayer
	_rig = _p1.get_node(^"CameraRig") as ThirdPersonCamera
	_camera = _rig.get_node(^"SpringArm3D/Camera3D") as Camera3D
	await _test_first_picture(world)
	await _test_back_to_the_wall()
	await _test_under_the_ramp(world)
	await _test_under_the_arch(world)


## The first picture is drawn before any _process or physics tick, so the camera has
## to be in place as soon as the wizard enters the tree.
func _test_first_picture(world: Node3D) -> void:
	await _drawn_eye()
	var newcomer: WizardPlayer = (load(_p1.scene_file_path) as PackedScene).instantiate() as WizardPlayer
	newcomer.transform = _p1.transform
	world.add_child(newcomer)
	var first: Vector3 = (newcomer.get_node(^"CameraRig/SpringArm3D/Camera3D") as Camera3D).position
	_assert(first.is_equal_approx(_camera.position),
		"first picture: the camera is already where it stays (%s, stays at %s)"
		% [first, _camera.position])
	newcomer.free()
	_camera.make_current()


func _test_back_to_the_wall() -> void:
	var hat: MeshInstance3D = _p1.get_node(^"VisualRoot").find_child(
		"hat", true, false) as MeshInstance3D
	for wall: String in WALL_SPOTS:
		for pitch: float in PITCHES:
			var eye: Vector3 = await _eye_from(WALL_SPOTS[wall], 0.0, pitch)
			var hat_box: AABB = hat.global_transform * hat.get_aabb()
			_assert(not hat_box.grow(_camera.near).has_point(eye),
				"back to the %s, pitch %.2f: the camera is outside the hat (%s)"
				% [wall, pitch, _p1.to_local(eye)])


func _test_under_the_ramp(world: Node3D) -> void:
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	for spot: Vector3 in RAMP_SPOTS:
		var hidden_at: Array[String] = []
		for quarter: int in 4:
			for pitch: float in PITCHES:
				var eye: Vector3 = await _eye_from(spot, quarter * PI / 2.0, pitch)
				if not space.intersect_ray(PhysicsRayQueryParameters3D.create(
						_p1.get_head_anchor_position(), eye, 1)).is_empty():
					hidden_at.append("%d deg, pitch %.2f" % [quarter * 90, pitch])
		_assert(hidden_at.is_empty(),
			"under the ramp at z %.0f: the camera sees the wizard %s" % [spot.z, hidden_at])


func _test_under_the_arch(world: Node3D) -> void:
	var broom: Broom = world.get_node(^"Broom") as Broom
	for wizard_name: String in ["WizardPlayer", "WizardPlayerP2"]:
		var wizard: WizardPlayer = world.get_node(wizard_name) as WizardPlayer
		wizard.global_position = broom.global_position + Vector3(1.5, -0.6, 0.0)
		(wizard.get_node(^"SeatController") as SeatController).try_board()
	_assert(broom.get_crew_count() == 2, "both wizards board for the arch pass")
	broom.break_anchor()
	broom.freeze = true
	broom.global_position = Vector3(0.0, ARCH_HEIGHTS[0], ARCH_FROM_Z)
	await _physics_frames(90)
	for height: float in ARCH_HEIGHTS:
		for pitch: float in ARCH_PITCHES:
			var closest: float = INF
			var z: float = ARCH_FROM_Z
			while z > ARCH_TO_Z:
				broom.global_position = Vector3(0.0, height, z)
				_rig.apply_look_delta(-_rig.get_yaw(), pitch - _rig.get_pitch())
				await _physics_frames(1)
				var eye: Vector3 = await _drawn_eye()
				closest = minf(closest, eye.distance_to(_p1.get_head_anchor_position()))
				z -= FLIGHT_STEP_M
			_assert(closest > ARCH_CLEARANCE_M,
				"arch at %.1f m, pitch %.2f: the camera stays off the hat (closest %.2f m)"
				% [height, pitch, closest])


func _eye_from(spot: Vector3, yaw: float, pitch: float) -> Vector3:
	_p1.global_position = spot
	_p1.velocity = Vector3.ZERO
	_rig.apply_look_delta(yaw - _rig.get_yaw(), pitch - _rig.get_pitch())
	await _physics_frames(6)
	return await _drawn_eye()


## SpringArm3D moves the camera on every physics tick and the rig places it again
## in _process. A timer fires after every _process, so this reads the drawn spot.
func _drawn_eye() -> Vector3:
	await _tree.create_timer(0.0).timeout
	return _camera.get_camera_transform().origin


func _physics_frames(count: int) -> void:
	for i: int in count:
		await _tree.physics_frame


func _assert(condition: bool, label: String) -> void:
	if condition:
		passed += 1
		print("PASS: %s" % label)
	else:
		failed += 1
		push_error("FAIL: %s" % label)
