class_name BroomTestSuite
extends Node
## Testes headless de fisica/controle do M0.3, chamados por tests/run_tests.gd.
## Exercita as acoes reais p1_*/p2_* via Input.action_press (split local).

const BROOM_SCENE: PackedScene = preload("res://scenes/vehicles/broom.tscn")
const WIZARD_SCENE: PackedScene = preload("res://scenes/player/wizard_player.tscn")

var _passed: int = 0
var _failures: int = 0
var _broom: Broom

func run() -> Array[int]:
	_spawn_arena()
	await _frames(5)
	_test_contracts()
	await _test_stabilize_and_hover()
	await _test_split_axes()
	await _test_turbo()
	await _test_weight_effect()
	await _test_anchor()
	await _test_brake()
	await _test_boarding()
	_release_all()
	return [_passed, _failures]

func _spawn_arena() -> void:
	var floor_body: StaticBody3D = StaticBody3D.new()
	floor_body.collision_layer = 1
	floor_body.collision_mask = 0
	var shape_node: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(300.0, 1.0, 300.0)
	shape_node.shape = box
	shape_node.position = Vector3(0.0, -0.5, 0.0)
	floor_body.add_child(shape_node)
	add_child(floor_body)
	_broom = BROOM_SCENE.instantiate() as Broom
	_broom.position = Vector3(0.0, 6.0, 0.0)
	add_child(_broom)

func _test_contracts() -> void:
	_assert_true(_broom != null, "broom.tscn instantiates as Broom (RigidBody3D)")
	_assert_true(_broom.is_in_group(&"broom"), "Broom is in group broom")
	_assert_eq_int(_broom.collision_layer, 4, "Broom collision_layer == 4 (layer 3 broom)")
	_assert_eq_int(_broom.collision_mask, 111, "Broom collision_mask == 111 (1,2,3,4,6,7)")
	_assert_true(_broom.data != null and _broom.data.id == &"apprentice_broom",
			"Apprentice BroomData .tres loaded")
	_assert_true(_broom.get_node_or_null("Seat1") is Marker3D, "Seat1 marker exists")
	_assert_true(_broom.get_node_or_null("Seat2") is Marker3D, "Seat2 marker exists")
	_assert_true(_broom.get_node_or_null("CargoAnchor") is Marker3D, "CargoAnchor exists")
	_assert_true(absf(_broom.get_total_mass_kg() - 200.0) < 0.01,
			"Total mass = casco 60 + 2 magos x 70 = 200 kg")

func _test_stabilize_and_hover() -> void:
	await _reset(Vector3(0.0, 6.0, 0.0), Vector3(0.0, 0.0, deg_to_rad(35.0)))
	await _frames(150)
	var tilt_deg: float = rad_to_deg(absf(atan2(
			_broom.global_transform.basis.x.y, _broom.global_transform.basis.x.x)))
	_assert_true(tilt_deg < 10.0,
			"Auto-stabilization levels 35deg roll to <10deg (got %.1f)" % tilt_deg)
	_assert_true(absf(_broom.global_position.y - 6.0) < 0.8,
			"Hover holds altitude without alt input (y=%.2f)" % _broom.global_position.y)

func _test_split_axes() -> void:
	await _reset(Vector3(0.0, 4.0, 0.0), Vector3.ZERO)
	var heading0: float = _heading_deg()
	var y0: float = _broom.global_position.y
	Input.action_press(&"p1_yaw_right")
	await _frames(60)
	Input.action_release(&"p1_yaw_right")
	var turned: float = absf(angle_difference(deg_to_rad(heading0), deg_to_rad(_heading_deg())))
	_assert_true(rad_to_deg(turned) > 20.0,
			"P1 yaw turns the broom (%.1f deg in 1s)" % rad_to_deg(turned))
	_assert_true(absf(_broom.global_position.y - y0) < 0.6,
			"P1 alone does not change altitude (dy=%.2f)" % (_broom.global_position.y - y0))
	var y1: float = _broom.global_position.y
	Input.action_press(&"p2_alt_up")
	await _frames(90)
	Input.action_release(&"p2_alt_up")
	_assert_true(_broom.global_position.y - y1 > 2.0,
			"P2 alt_up climbs >2m in 1.5s (dy=%.2f)" % (_broom.global_position.y - y1))

func _test_turbo() -> void:
	await _reset(Vector3(0.0, 6.0, 40.0), Vector3.ZERO)
	await _frames(120)
	var cruise: float = _horizontal_speed()
	Input.action_press(&"p1_turbo")
	await _frames(120)
	Input.action_release(&"p1_turbo")
	var turbo_speed: float = _horizontal_speed()
	_assert_true(cruise > 3.4, "Cruise speed reached (%.2f m/s)" % cruise)
	_assert_true(turbo_speed > cruise + 2.5,
			"P1 turbo boosts speed (%.2f -> %.2f m/s)" % [cruise, turbo_speed])

func _test_weight_effect() -> void:
	await _reset(Vector3(0.0, 4.0, 0.0), Vector3.ZERO)
	Input.action_press(&"p2_alt_up")
	await _frames(60)
	Input.action_release(&"p2_alt_up")
	var light_gain: float = _broom.global_position.y - 4.0

	await _reset(Vector3(0.0, 4.0, 0.0), Vector3.ZERO)
	_broom.set_cargo(160.0, 0.7)
	_assert_true(absf(_broom.mass - 360.0) < 0.01,
			"Cargo adds to RigidBody mass (%.0f kg)" % _broom.mass)
	Input.action_press(&"p2_alt_up")
	await _frames(60)
	Input.action_release(&"p2_alt_up")
	var heavy_gain: float = _broom.global_position.y - 4.0
	_assert_true(heavy_gain < light_gain * 0.75,
			"Heavy cargo climbs slower (light %.2fm vs heavy %.2fm in 1s)"
			% [light_gain, heavy_gain])
	var tilt_deg: float = rad_to_deg(atan2(
			_broom.global_transform.basis.x.y, _broom.global_transform.basis.x.x))
	_assert_true(tilt_deg < -5.0,
			"Lateral cargo tilts broom to the heavy side (roll %.1f deg)" % tilt_deg)
	_broom.set_cargo(0.0)

func _test_anchor() -> void:
	await _reset(Vector3(0.0, 0.45, 0.0), Vector3.ZERO)
	await _frames(120)
	_assert_true(_broom.is_anchored(), "Auto-anchor engages after slow landing")
	var anchored_pos: Vector3 = _broom.global_position
	var heading0: float = _heading_deg()
	Input.action_press(&"p1_yaw_right")
	await _frames(60)
	Input.action_release(&"p1_yaw_right")
	_assert_true(_broom.global_position.distance_to(anchored_pos) < 0.05,
			"Anchored broom does not drift")
	_assert_true(absf(angle_difference(deg_to_rad(heading0),
			deg_to_rad(_heading_deg()))) < 0.02, "Anchored broom ignores yaw")
	Input.action_press(&"p2_alt_up")
	await _frames(90)
	Input.action_release(&"p2_alt_up")
	_assert_true(not _broom.is_anchored(), "Holding alt_up releases the anchor")
	_assert_true(_broom.global_position.y > anchored_pos.y + 1.0,
			"Broom takes off after anchor release (y=%.2f)" % _broom.global_position.y)

func _test_brake() -> void:
	await _reset(Vector3(0.0, 6.0, 40.0), Vector3.ZERO)
	await _frames(120)
	var cruise: float = _horizontal_speed()
	Input.action_press(&"p2_winch")
	await _frames(120)
	Input.action_release(&"p2_winch")
	_assert_true(_horizontal_speed() < cruise * 0.35,
			"P2 brake (p2_winch) stops the drift (%.2f -> %.2f m/s)"
			% [cruise, _horizontal_speed()])

func _test_boarding() -> void:
	await _reset(Vector3(0.0, 0.45, 0.0), Vector3.ZERO)
	await _frames(120)
	_assert_true(_broom.is_anchored(), "Broom anchored before boarding")
	var wizard: WizardPlayer = WIZARD_SCENE.instantiate() as WizardPlayer
	wizard.position = Vector3(1.6, 0.05, 0.0)
	add_child(wizard)
	var wizard2: WizardPlayer = WIZARD_SCENE.instantiate() as WizardPlayer
	wizard2.position = Vector3(-3.0, 0.05, 3.0)
	add_child(wizard2)
	await _frames(10)
	var shape1: Shape3D = (wizard.get_node("CollisionShape3D") as CollisionShape3D).shape
	var shape2: Shape3D = (wizard2.get_node("CollisionShape3D") as CollisionShape3D).shape
	_assert_true(shape1 != shape2, "Each wizard instance owns its capsule shape")
	var seat: SeatController = wizard.get_node("SeatController") as SeatController
	_assert_true(seat != null, "SeatController exists on wizard")
	await _tap(&"grab_interact")
	_assert_true(seat.is_seated() and wizard.is_seated(), "Wizard boards anchored broom")
	_assert_eq_int(seat.get_seat_index(), 0, "First wizard takes Seat1")
	_assert_eq_int(wizard.collision_mask & 4, 0, "Seated wizard ignores hull layer")
	_assert_eq_int(_broom.get_crew_count(), 1, "Crew count follows boarding")
	Input.action_press(&"p2_alt_up")
	await _frames(90)
	Input.action_release(&"p2_alt_up")
	var marker: Marker3D = _broom.get_seat_marker(0)
	_assert_true(wizard.global_position.distance_to(marker.global_position) < 0.15,
			"Seated wizard locked to seat in flight (y=%.2f)" % wizard.global_position.y)
	await _tap(&"grab_interact")
	_assert_true(seat.is_seated(), "Cannot disembark mid-flight in M0")
	Input.action_press(&"p2_alt_down")
	for i: int in 360:
		await get_tree().physics_frame
		if _broom.is_anchored():
			break
	Input.action_release(&"p2_alt_down")
	_assert_true(_broom.is_anchored(), "Broom re-anchors after landing with crew")
	await _tap(&"grab_interact")
	_assert_true(not seat.is_seated() and not wizard.is_seated(),
			"Wizard disembarks after landing")
	_assert_eq_int(wizard.collision_mask, 239, "Collision mask restored after disembark")
	wizard.queue_free()
	wizard2.queue_free()
	await _frames(5)

func _tap(action: StringName) -> void:
	Input.action_press(action)
	await _frames(3)
	Input.action_release(action)
	await _frames(3)

func _reset(pos: Vector3, rot: Vector3) -> void:
	_release_all()
	_broom.break_anchor()
	_broom.set_cargo(0.0)
	_broom.freeze = true
	_broom.global_position = pos
	_broom.rotation = rot
	_broom.linear_velocity = Vector3.ZERO
	_broom.angular_velocity = Vector3.ZERO
	await _frames(2)
	_broom.freeze = false
	await _frames(2)

func _heading_deg() -> float:
	var fwd: Vector3 = -_broom.global_transform.basis.z
	return rad_to_deg(atan2(-fwd.x, -fwd.z))

func _horizontal_speed() -> float:
	return Vector2(_broom.linear_velocity.x, _broom.linear_velocity.z).length()

func _release_all() -> void:
	for action: StringName in [&"grab_interact", &"p1_yaw_left", &"p1_yaw_right", &"p1_turbo",
			&"p2_alt_up", &"p2_alt_down", &"p2_winch"]:
		Input.action_release(action)

func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame

func _assert_true(condition: bool, label: String) -> void:
	if condition:
		_passed += 1
		print("PASS: %s" % label)
	else:
		_failures += 1
		push_error("FAIL: %s" % label)

func _assert_eq_int(actual: int, expected: int, label: String) -> void:
	_assert_true(actual == expected, "%s (got %d)" % [label, actual])
