extends BroomYardCheck
## The rules of the winch, the crane and the sliding load that one game can prove
## alone: what the hook holds, what holds the hook, and what a crash does to a crate.
## Intent: docs/PROGRESS.md M1.4 "reboca com forca de mola simulada no host; nenhuma
## cadeia fisica segmentada" and what M1.3 left for it ("segurar carga escorregando"),
## with docs/GDD.md 3.2 (the winch also moors the broom; a wizard out of the seat can
## hold sliding cargo).
## Run: godot --headless --path . --script res://tests/winch_rules_check.gd

const CRATE: PackedScene = preload("res://scenes/objects/shared_crate.tscn")
const POST: PackedScene = preload("res://scenes/objects/mooring_post.tscn")
const WIZARD: PackedScene = preload("res://scenes/player/remote_wizard.tscn")
const CRASH: float = 8.0
const BUMP: float = 5.0
const FLOOR_DROP_M: float = 3.0


func _run() -> void:
	await _a_spring_and_no_chain_tows_the_crate()
	await _a_wall_keeps_the_hook_out()
	await _a_crate_can_be_hooked_however_it_lies()
	await _a_post_moors_the_broom()
	await _the_crane_needs_a_pilot_in_the_air()
	await _the_crane_stores_nothing_against_what_stops_it()
	await _a_crash_empties_the_basket_unless_somebody_holds_on()
	await _what_falls_out_can_be_picked_up_again()
	_finish("WINCH RULES")


func _a_spring_and_no_chain_tows_the_crate() -> void:
	var broom: Broom = _new_broom()
	_fill(broom, 2)
	_add_floor(broom.position)
	var crate: RigidBody3D = _add(CRATE, broom.position + Vector3(0.0, 0.55 - FLOOR_DROP_M, -5.0))
	broom.set_input_override(0.0, false, 0.0, true)
	await _until(func() -> bool: return crate.linear_velocity.length() < 0.01)
	var parts: int = _physics_parts()
	_shoot_at(broom, crate)
	await _until(func() -> bool: return broom.get_winch().get_load() == crate)
	_equal(broom.get_winch().get_load(), crate, "the hook holds the crate")
	broom.set_input_override(0.0, true, 0.0)
	var start: float = crate.position.z
	var longest_m: float = 0.0
	while crate.position.z > start - 8.0 and broom.get_winch().get_load() == crate:
		await physics_frame
		longest_m = maxf(longest_m, _rope_m(broom))
	_equal([crate.position.z <= start - 8.0, longest_m < 7.0], [true, true],
			"it comes along on a rope that hardly stretches (%.1f m at most)" % longest_m)
	_equal(_physics_parts(), parts, "with no body and no joint more than before")
	broom.get_winch().use(Vector3.ZERO, Vector3.FORWARD)
	await _until(func() -> bool: return broom.get_winch().get_state() == Winch.State.STOWED)
	_equal([broom.get_winch().get_load(), broom.get_winch().get_hanging_mass()], [null, 0.0], "until it is let go")


func _a_wall_keeps_the_hook_out() -> void:
	var broom: Broom = _new_broom()
	_fill(broom, 2)
	broom.freeze = true
	var crate: RigidBody3D = _add(CRATE, broom.position + Vector3(0.0, 0.0, -9.0))
	crate.freeze = true
	await physics_frame
	await physics_frame
	var eye: Vector3 = broom.position + Vector3.UP
	var aim: Vector3 = (WinchAim.hook_point(crate) - eye).normalized()
	_equal(broom.get_winch().find_target(eye, aim), crate, "a crate in the open can be hooked")
	var nearer: RigidBody3D = _add(CRATE, broom.position + Vector3(0.0, 0.0, -5.0))
	nearer.freeze = true
	await physics_frame
	await physics_frame
	_equal(broom.get_winch().find_target(eye, aim), nearer, "one that stands in its way is what the hook would catch")
	nearer.free()
	_add_block(broom.position + Vector3(0.0, -5.6, -8.0), Vector3(12.0, 12.0, 0.3))
	await physics_frame
	await physics_frame
	_equal(broom.get_winch().find_target(eye, aim), crate, "and one whose ring shows over a low wall")
	_add_wall(broom.position + Vector3(0.0, 0.0, -6.0))
	await physics_frame
	await physics_frame
	_equal(broom.get_winch().find_target(eye, aim), null, "not one behind a wall")
	var seen: Array[String] = []
	broom.get_winch().caught.connect(seen.append.bind("caught"))
	broom.get_winch().stowed.connect(seen.append.bind("stowed"))
	_equal(broom.get_winch().use(eye, aim), true, "the hook flies out all the same")
	_equal(broom.get_winch().use(eye, aim), false, "only once")
	await _until(func() -> bool: return not seen.is_empty())
	_equal(seen, ["stowed"], "and comes back from the wall with nothing")


## Thrown and spilled crates tumble. On its ring, or against a wall, a crate has the ring
## inside the floor or the wall, which from low and far is what a hook would meet first.
func _a_crate_can_be_hooked_however_it_lies() -> void:
	for turned: Vector3 in [Vector3(PI, 0.0, 0.0), Vector3(0.0, 0.0, -PI / 2.0)]:
		for place: Vector3 in [Vector3(0.0, -4.47, -4.0), Vector3(0.0, -1.47, -10.3)]:
			var broom: Broom = _new_broom()
			var winch: Winch = broom.get_winch()
			_fill(broom, 2)
			broom.freeze = true
			_add_floor(broom.position + Vector3.UP * (place.y - 0.53 + FLOOR_DROP_M))
			_add_block(broom.position + Vector3.RIGHT * 1.03, Vector3(1.0, 12.0, 30.0))
			var crate: RigidBody3D = _add(CRATE, broom.position + place)
			crate.rotation = turned
			await physics_frame
			await physics_frame
			var eye: Vector3 = broom.position + Vector3.UP
			var aim: Vector3 = (crate.position - eye).normalized()
			var lit: Array = [winch.find_target(eye, aim), winch.find_below(BroomCrane.GRASP_M)]
			winch.use(eye, aim)
			await _until(func() -> bool: return winch.get_state() != Winch.State.OUT)
			_equal(lit + [winch.get_load()], [crate, crate if place.z > -5.0 else null, crate],
					"turned over by %.0v degrees and %.1f m ahead, a crate lights up and is caught"
					% [turned * 180.0 / PI, -place.z])
			await _until(func() -> bool: return crate.position.distance_to(winch.get_muzzle_position()) < 2.9)
			_equal(crate.position.distance_to(winch.get_muzzle_position()) < 2.9, true, "and comes along")


## GDD 3.2: the winch holds the broom in an emergency landing. The post stands aside, so
## that only the rope can stop the broom and not the post itself.
func _a_post_moors_the_broom() -> void:
	var brooms: Array[Broom] = [_new_broom(), _new_broom()]
	for broom: Broom in brooms:
		_fill(broom, 2)
	var post: PhysicsBody3D = _add(POST, brooms[0].position + Vector3(5.0, -2.0, 0.0))
	await physics_frame
	_shoot_at(brooms[0], post)
	await _until(func() -> bool: return brooms[0].get_winch().get_load() == post)
	for broom: Broom in brooms:
		broom.set_input_override(0.0, true, 0.0)
	await create_timer(3.0).timeout
	var flown_m: Array = brooms.map(func(broom: Broom) -> float: return -broom.position.z)
	_equal([flown_m[0] < 9.0, flown_m[1] > 14.0], [true, true],
			"a broom at full turbo stays at its post (%.1f m), a free one is gone (%.1f m)" % flown_m)


func _the_crane_needs_a_pilot_in_the_air() -> void:
	var broom: Broom = _new_broom()
	var crew: Array[Node] = _fill(broom, 2)
	broom.engage_anchor()
	_equal(broom.get_crane().toggle(), false, "an anchored broom does not hover")
	broom.break_anchor()
	_equal([broom.get_crane().toggle(), broom.get_crane().is_on()], [true, true], "in the air it does")
	await physics_frame
	broom.release_seat(crew[0])
	await _until(func() -> bool: return not broom.get_crane().is_on())
	_equal(broom.get_crane().is_on(), false, "until nobody steers")


## Lowering onto a roof is what the mode is for. What a seat holds against it must neither
## have to be undone nor come out when the roof is gone.
func _the_crane_stores_nothing_against_what_stops_it() -> void:
	var brooms: Array[Broom] = []
	var blocks: Array[StaticBody3D] = []
	var ways: Array[float] = [-1.0, 1.0, -1.0, 1.0]
	for way: float in ways:
		var broom: Broom = _new_broom()
		brooms.append(broom)
		_fill(broom, 2)
		blocks.append(_add_block(broom.position + Vector3.UP * way * 3.5, Vector3(12.0, 1.0, 12.0)))
		broom.get_crane().toggle()
		broom.set_input_override(0.0, false, way)
	await create_timer(6.0).timeout
	var stopped: Array = brooms.map(func(broom: Broom) -> float: return broom.position.y)
	for each: int in 4:
		brooms[each].set_input_override(0.0, false, -ways[each] if each < 2 else 0.0)
		if each >= 2:
			blocks[each].free()
	await create_timer(1.0).timeout
	var on_m: Array = range(4).map(func(each: int) -> float:
		return (brooms[each].position.y - stopped[each]) * ways[each])
	_equal(brooms.map(func(broom: Broom) -> bool: return broom.get_crane().is_on()), [true, true, true, true],
			"resting against something, the crane stays on")
	_equal(on_m.map(func(metres: float) -> bool: return metres < -0.3), [true, true, false, false],
			"turned back, it comes back within a second (%.2f and %.2f m)" % [-on_m[0], -on_m[1]])
	_equal([on_m[2] < 1.0, on_m[3] < 1.0], [true, true],
			"let go and with nothing in its way, it goes on by less than a metre (%.2f and %.2f m)" % [on_m[2], on_m[3]])


func _a_crash_empties_the_basket_unless_somebody_holds_on() -> void:
	var left: Array[int] = []
	var told: Array[Array] = [[], [], []]
	var brooms: Array[Broom] = []
	for case: int in 3:
		var broom: Broom = _loaded_broom()
		brooms.append(broom)
		broom.get_cargo().cargo_slid.connect(told[case].append)
		_add_wall(broom.position + Vector3.FORWARD * 4.0)
		broom.linear_velocity = Vector3.FORWARD * (BUMP if case == 2 else CRASH)
	brooms[1].swap_seats(0, 1)
	var knocked: Array[int] = [0]
	for broom: Broom in brooms:
		broom.impact_wobble.connect(func(_speed: float) -> void: knocked[0] += 1, CONNECT_ONE_SHOT)
	await _until(func() -> bool: return knocked[0] == 3)
	await physics_frame
	for broom: Broom in brooms:
		left.append(broom.get_cargo_count())
	_equal([knocked[0], left, told], [3, [0, 1, 1], [[false], [true], []]],
			"a crash throws the crate out, unless somebody between seats holds it, and a bump does not")


func _what_falls_out_can_be_picked_up_again() -> void:
	var broom: Broom = _loaded_broom()
	broom.freeze = true
	_add_floor(broom.position)
	var crate: RigidBody3D = broom.get_cargo().get_items()[0].body
	broom.get_cargo().spill_all(Vector3.ZERO)
	await _until(func() -> bool: return crate.linear_velocity.length() < 0.01)
	_equal([absf(crate.position.y - broom.position.y + FLOOR_DROP_M - 0.525) < 0.05, WinchAim.is_target(crate),
			crate.is_in_group(&"grabbable")], [true, true, true], "a spilled crate lies on the floor for hands and hook")


## With real wizards aboard and the host's rules, and a crate in the basket.
func _loaded_broom() -> Broom:
	var broom: Broom = _new_broom()
	broom.set_group_size(2)
	for seat: int in 2:
		var wizard: RemoteWizard = WIZARD.instantiate() as RemoteWizard
		root.add_child(wizard)
		broom.claim_seat(wizard, seat)
	broom.set_meta(&"referee", BroomReferee.new(broom, SeatSwaps.new(broom), null))
	broom.get_cargo().deposit(_add(CRATE, broom.position) as RigidBody3D, broom.position)
	return broom


func _shoot_at(broom: Broom, target: PhysicsBody3D) -> void:
	var eye: Vector3 = broom.position + Vector3.UP
	broom.get_winch().use(eye, (WinchAim.hook_point(target) - eye).normalized())


func _rope_m(broom: Broom) -> float:
	return broom.get_winch().get_hook_position().distance_to(broom.get_winch().get_muzzle_position())


func _physics_parts() -> int:
	return root.find_children("*", "PhysicsBody3D", true, false).size() \
			+ root.find_children("*", "Joint3D", true, false).size()


func _add_floor(under: Vector3) -> void:
	_add_block(under + Vector3.DOWN * (FLOOR_DROP_M + 0.5), Vector3(30.0, 1.0, 60.0))


func _add(scene: PackedScene, place: Vector3) -> PhysicsBody3D:
	var body: PhysicsBody3D = scene.instantiate() as PhysicsBody3D
	body.position = place
	root.add_child(body)
	return body
