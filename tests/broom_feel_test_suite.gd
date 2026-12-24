class_name BroomFeelTestSuite
extends Node
## decola, input por assento, deriva/turbo com custo, pouso legivel, wobble.
const BROOM_SCENE: PackedScene = preload("res://scenes/vehicles/broom.tscn")
var _passed: int = 0
var _failures: int = 0
var _broom: Broom
var _dummy1: Node = BroomDummy.new(0)
var _dummy2: Node = BroomDummy.new(1)

func run() -> Array[int]:
	_spawn_arena()
	await _frames(5)
	await _test_empty_broom_never_takes_off()
	await _test_seat_locked_input()
	await _test_drift_turbo_brake()
	await _test_turbo_overheat_cost()
	await _test_landing_signals()
	await _test_impact_wobble_recovers()
	_release_all()
	_broom.queue_free()
	await _frames(3)
	return [_passed, _failures]
func _spawn_arena() -> void:
	_add_static_box(Vector3(0.0, -0.5, 0.0), Vector3(300.0, 1.0, 300.0))
	_add_static_box(Vector3(60.0, 4.0, -10.0), Vector3(12.0, 12.0, 1.0))
	_broom = BROOM_SCENE.instantiate() as Broom
	_broom.position = Vector3(0.0, 6.0, 0.0)
	add_child(_broom)
	add_child(_dummy1)
	add_child(_dummy2)
func _add_static_box(pos: Vector3, size: Vector3) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape_node: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape_node.shape = box
	body.add_child(shape_node)
	body.position = pos
	add_child(body)
func _test_empty_broom_never_takes_off() -> void:
	await _reset(Vector3(0.0, 0.45, 0.0), false)
	await _frames(90)
	_assert(_broom.is_anchored() and _broom.get_crew_count() == 0,
			"Empty broom anchors parked with no crew")
	var parked: Vector3 = _broom.global_position
	Input.action_press(&"p2_alt_up")
	Input.action_press(&"p1_yaw_right")
	Input.action_press(&"p1_turbo")
	await _frames(90)
	_release_all()
	_assert(_broom.is_anchored(), "Empty broom does NOT take off on P2 alt_up")
	_assert(_broom.global_position.distance_to(parked) < 0.05,
			"Empty broom does not drift on yaw/turbo input")
	_assert(_broom.get_propulsion_state() == &"anchored", "State reads anchored parked")
	await _reset(Vector3(0.0, 3.0, 20.0), false)
	for i: int in 360:
		await get_tree().physics_frame
		if _broom.is_anchored():
			break
	_assert(_broom.is_anchored(), "Empty airborne broom sinks and re-anchors alone")
	_assert(absf(_broom.global_position.z - 20.0) < 0.6,
			"Empty broom does not cruise away (dz=%.2f)" % (_broom.global_position.z - 20.0))
func _test_seat_locked_input() -> void:
	await _reset(Vector3(0.0, 6.0, 0.0), false)
	_broom.claim_seat(_dummy1)
	var y0: float = _broom.global_position.y
	Input.action_press(&"p2_alt_up")
	Input.action_press(&"p2_winch")
	await _frames(60)
	_release_all()
	_assert(absf(_broom.global_position.y - y0) < 0.35,
			"Seat2 empty: P2 altitude/brake input is dead (dy=%.2f)"
			% (_broom.global_position.y - y0))
	_assert(not _broom.is_braking(), "Seat2 empty: brake does not engage")
	var heading0: float = _heading_deg()
	Input.action_press(&"p1_yaw_right")
	await _frames(60)
	Input.action_release(&"p1_yaw_right")
	_assert(_heading_delta(heading0) > 20.0,
			"Seat1 occupied: P1 yaw works (%.1f deg)" % _heading_delta(heading0))
	_broom.claim_seat(_dummy2)
	_broom.release_seat(_dummy1)
	await _frames(30)
	heading0 = _heading_deg()
	Input.action_press(&"p1_yaw_right")
	Input.action_press(&"p1_turbo")
	await _frames(90)
	_release_all()
	_assert(_heading_delta(heading0) < 4.0,
			"Seat1 empty: P1 yaw is dead (%.1f deg)" % _heading_delta(heading0))
	_assert(_horizontal_speed() < 2.6,
			"Seat1 empty: turbo is dead, drift only (%.2f m/s)" % _horizontal_speed())
	_assert(not _broom.is_turbo_active(), "Seat1 empty: turbo never activates")
	var y1: float = _broom.global_position.y
	Input.action_press(&"p2_alt_up")
	await _frames(60)
	Input.action_release(&"p2_alt_up")
	_assert(_broom.global_position.y - y1 > 1.2,
			"Seat2 occupied: P2 altitude works (dy=%.2f)" % (_broom.global_position.y - y1))
func _test_drift_turbo_brake() -> void:
	await _reset(Vector3(0.0, 6.0, 40.0), true)
	await _frames(120)
	var drift: float = _horizontal_speed()
	_assert(drift > 0.9 and drift < 2.1,
			"No turbo = slow legible drift, not forced cruise (%.2f m/s)" % drift)
	_assert(_broom.get_propulsion_state() == &"drift", "Propulsion state reads drift")
	Input.action_press(&"p1_turbo")
	await _frames(120)
	var turbo_speed: float = _horizontal_speed()
	_assert(turbo_speed > drift + 3.5,
			"P1 turbo boosts speed (%.2f -> %.2f m/s)" % [drift, turbo_speed])
	_assert(_broom.get_turbo_charge() < 0.75,
			"Turbo spends charge (%.2f left)" % _broom.get_turbo_charge())
	Input.action_release(&"p1_turbo")
	Input.action_press(&"p2_winch")
	await _frames(120)
	Input.action_release(&"p2_winch")
	_assert(_horizontal_speed() < drift * 0.35,
			"P2 brake stops the drift (%.2f m/s)" % _horizontal_speed())
func _test_turbo_overheat_cost() -> void:
	await _reset(Vector3(0.0, 6.0, 90.0), true)
	Input.action_press(&"p1_turbo")
	for i: int in 420:
		await get_tree().physics_frame
		if _broom.is_turbo_overheated():
			break
	_assert(_broom.is_turbo_overheated() and _broom.get_turbo_charge() <= 0.01,
			"Held turbo overheats at empty charge")
	_assert(not _broom.is_turbo_active(), "Overheated turbo cuts out")
	await _frames(90)
	_assert(_horizontal_speed() < 3.5,
			"Overheated broom falls back toward drift (%.2f m/s)" % _horizontal_speed())
	Input.action_release(&"p1_turbo")
	await _frames(150)
	_assert(not _broom.is_turbo_overheated() and _broom.get_turbo_charge() > 0.4,
			"Releasing turbo cools and recharges (%.2f)" % _broom.get_turbo_charge())
	Input.action_press(&"p1_turbo")
	await _frames(30)
	Input.action_release(&"p1_turbo")
	_assert(_broom.is_turbo_active() or _broom.get_turbo_charge() < 0.65,
			"Turbo works again after cooldown")
func _test_landing_signals() -> void:
	await _reset(Vector3(0.0, 4.5, 0.0), true)
	var states: Array[int] = []
	var on_state: Callable = func(state: int) -> void: states.append(state)
	_broom.landing_state_changed.connect(on_state)
	Input.action_press(&"p2_alt_down")
	Input.action_press(&"p2_winch")
	for i: int in 300:
		await get_tree().physics_frame
		if _broom.global_position.y <= 0.75:
			break
	_release_all()
	var saw_ready: bool = false
	var saw_anchor_mesh: bool = false
	var max_progress: float = 0.0
	for i: int in 360:
		await get_tree().physics_frame
		saw_ready = saw_ready or _broom.is_landing_ready()
		saw_anchor_mesh = saw_anchor_mesh \
				or (_broom.get_node("Visual/AnchorMesh") as MeshInstance3D).visible
		max_progress = maxf(max_progress, _broom.get_anchor_progress())
		if _broom.is_anchored():
			break
	_broom.landing_state_changed.disconnect(on_state)
	_assert(_broom.is_anchored(), "Landing ends anchored")
	_assert(states.has(Broom.LandingState.APPROACH), "Landing signal: APPROACH seen")
	_assert(states.has(Broom.LandingState.READY_TO_ANCHOR),
			"Landing signal: READY_TO_ANCHOR seen before anchoring")
	_assert(states.size() > 0 and states[states.size() - 1] == Broom.LandingState.ANCHORED,
			"Landing signal: ends ANCHORED")
	_assert(saw_ready and saw_anchor_mesh,
			"Anchor torus visible while landing-ready (feedback, not just signal)")
	_assert(max_progress > 0.0, "Anchor progress is readable (max %.2f)" % max_progress)
	_assert(_broom.get_landing_state() == Broom.LandingState.ANCHORED,
			"Landing state getter agrees after anchoring")
func _test_impact_wobble_recovers() -> void:
	await _reset(Vector3(60.0, 4.0, 6.0), true)
	var impacts: Array[float] = []
	var on_impact: Callable = func(speed: float) -> void: impacts.append(speed)
	_broom.impact_wobble.connect(on_impact)
	Input.action_press(&"p1_turbo")
	var saw_wobbling: bool = false
	for i: int in 360:
		await get_tree().physics_frame
		saw_wobbling = saw_wobbling or _broom.is_wobbling()
		if impacts.size() > 0 and i > 30:
			break
	Input.action_release(&"p1_turbo")
	await _frames(10)
	saw_wobbling = saw_wobbling or _broom.is_wobbling()
	_broom.impact_wobble.disconnect(on_impact)
	_assert(impacts.size() > 0 and impacts[0] >= 3.0,
			"Wall collision at speed emits impact_wobble (%.2f m/s)"
			% (impacts[0] if impacts.size() > 0 else 0.0))
	_assert(saw_wobbling, "Collision generates comic wobble")
	_assert(_horizontal_speed() < impacts[0] * 0.8 if impacts.size() > 0 else false,
			"Bonk bleeds momentum (%.2f m/s after)" % _horizontal_speed())
	Input.action_press(&"p2_winch")
	Input.action_press(&"p2_alt_down")
	for i: int in 600:
		await get_tree().physics_frame
		if _broom.is_anchored():
			break
	_release_all()
	_assert(_broom.is_anchored(), "No softlock: broom lands and anchors after wobble")
	var tilt_deg: float = rad_to_deg(absf(atan2(
			_broom.global_transform.basis.x.y, _broom.global_transform.basis.x.x)))
	_assert(tilt_deg < 12.0, "Auto-stabilization recovers level (tilt %.1f deg)" % tilt_deg)
func _reset(pos: Vector3, crewed: bool) -> void:
	_release_all()
	_broom.break_anchor()
	_broom.set_cargo(0.0)
	_broom.release_seat(_dummy1)
	_broom.release_seat(_dummy2)
	if crewed:
		_broom.claim_seat(_dummy1)
		_broom.claim_seat(_dummy2)
	_broom.freeze = true
	_broom.global_position = pos
	_broom.rotation = Vector3.ZERO
	_broom.linear_velocity = Vector3.ZERO
	_broom.angular_velocity = Vector3.ZERO
	await _frames(2)
	_broom.freeze = false
	await _frames(2)
func _heading_deg() -> float:
	var fwd: Vector3 = -_broom.global_transform.basis.z
	return rad_to_deg(atan2(-fwd.x, -fwd.z))
func _heading_delta(from_deg: float) -> float:
	return rad_to_deg(absf(angle_difference(deg_to_rad(from_deg), deg_to_rad(_heading_deg()))))
func _horizontal_speed() -> float:
	return Vector2(_broom.linear_velocity.x, _broom.linear_velocity.z).length()
func _release_all() -> void:
	for action: StringName in [&"p1_yaw_left", &"p1_yaw_right", &"p1_turbo",
			&"p2_alt_up", &"p2_alt_down", &"p2_winch"]:
		Input.action_release(action)
func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame
func _assert(condition: bool, label: String) -> void:
	if condition:
		_passed += 1
		print("PASS: %s" % label)
	else:
		_failures += 1
		push_error("FAIL: %s" % label)
