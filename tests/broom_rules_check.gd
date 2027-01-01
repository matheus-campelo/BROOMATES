extends BroomYardCheck # seconds: 21 # green: ^BROOM RULES SUMMARY: [1-9][0-9]* passed, 0 failed
## The rules of the shared broom that one game can prove alone: who controls what,
## trading seats, the slide, the front shield, riders whose players dropped out and
## where a broom without riders ends.
## Intent: docs/GDD.md 3.2 (seat table by group size, swaps in flight, seats never
## decide who can play, nobody can forget the anchor), 3.6 (one pilot does it all in
## the free training) and docs/CONTRACTS.md 4.1 (the
## anchor) and 7.3 (how a swap is agreed on, and what a sleeping crew does to the broom).
## Run: godot --headless --path . --script res://tests/broom_rules_check.gd

## GDD 3.2. The pair has nobody else for the brake, so seat 2 has that too.
const SEATS: Dictionary[int, Array] = {
	1: [["yaw", "throttle", "turbo", "altitude", "brake", "winch"]],
	2: [["yaw", "throttle", "turbo"], ["altitude", "brake", "winch"]],
	3: [["yaw", "throttle", "turbo"], ["altitude", "brake"], ["winch", "shield"]],
	4: [["yaw", "horn"], ["throttle", "turbo", "brake"], ["altitude", "shield"], ["winch", "bait"]],
}
const SPEED: float = 8.0


func _run() -> void:
	_each_seat_has_its_part()
	_asking_goes_round_the_seats()
	await _a_sleeping_crew_comes_down()
	await _an_empty_broom_anchors_across_a_prop()
	await _the_shield_takes_a_crash_in_front()
	await _a_crash_throws_who_is_out_of_the_seat()
	await _four_climb_like_two()
	await _hovering_east_or_south_does_not_shake()
	_finish("BROOM RULES")


## Everybody holds everything down; only the seat decides what the broom hears.
func _each_seat_has_its_part() -> void:
	var broom: Broom = _new_broom()
	for group: int in SEATS:
		broom.set_group_size(group)
		var obeyed: Array = []
		for seat: int in group:
			var wizard: Node = _greedy_wizard()
			broom.claim_seat(wizard, seat)
			obeyed.append(_obeyed(broom, wizard))
			broom.release_seat(wizard)
		_equal(obeyed, SEATS[group], "group of %d: each seat has its own part" % group)
	var late: Node = _greedy_wizard()
	broom.claim_seat(late, 2)
	broom.get_crew().set_arriving(late, true)
	_equal(_obeyed(broom, late), [], "whoever is still on the way controls nothing")


func _asking_goes_round_the_seats() -> void:
	var broom: Broom = _new_broom()
	var pilot: Node = _fill(broom, 1)[0]
	var alone: SeatSwaps = SeatSwaps.new(broom)
	alone.ask(0)
	_equal([broom.get_crew().seat_of(pilot), alone.wanted()], [0, PackedInt32Array([-1])],
			"whoever trains alone has no seat to trade")
	broom.release_seat(pilot)
	var crew: Array[Node] = _fill(broom, 4)
	var swaps: SeatSwaps = SeatSwaps.new(broom)
	var asked: Array[int] = []
	for time: int in 4:
		swaps.ask(0)
		asked.append(swaps.wanted()[0])
	_equal(asked, [1, 2, 3, 1], "asking again asks the next seat, so every seat is within reach")
	swaps.ask(1)
	_equal(range(4).map(broom.get_crew().occupant_of), [crew[1], crew[0], crew[2], crew[3]],
			"whoever is asked accepts by asking too")
	swaps.ask(2)
	swaps.tick(SeatSwaps.OFFER_S + 0.1)
	swaps.ask(3)
	_equal([broom.get_crew().occupant_of(2), swaps.wanted()[3]], [crew[2], 0],
			"an offer that nobody took is over")
	broom.release_seat(crew[1])
	_equal([broom.get_crew().seat_of(crew[3]), swaps.wanted()], [3, PackedInt32Array([-1, -1, -1, -1])],
			"and so is every offer when somebody leaves")
	swaps.ask(3)
	_equal(broom.get_crew().seat_of(crew[3]), 0, "a free seat needs nobody's yes")


func _a_sleeping_crew_comes_down() -> void:
	var broom: Broom = _new_broom()
	var crew: Array[Node] = [_greedy_wizard(), _greedy_wizard()]
	for wizard: Node in crew:
		broom.claim_seat(wizard)
	crew[1].add_to_group(RemoteWizard.ASLEEP)
	_equal(_obeyed(broom, crew[1]), SEATS[2][0], "only who is awake controls anything")
	crew[0].add_to_group(RemoteWizard.ASLEEP)
	await _until(func() -> bool: return broom.linear_velocity.y < -0.5)
	_equal([broom.linear_velocity.y < -0.5, broom.get_crew().occupants().size()], [true, 2],
			"with everyone asleep the broom comes down with them aboard")


## Something under the nose, and nothing under the middle, where the ground is measured.
func _an_empty_broom_anchors_across_a_prop() -> void:
	var under_nose: Vector3 = Vector3(0.0, -1.5, -1.2)
	var empty: Broom = _new_broom()
	var prop: StaticBody3D = _add_block(empty.position + under_nose, Vector3.ONE)
	var ridden: Broom = _new_broom()
	_add_block(ridden.position + under_nose, Vector3.ONE)
	_fill(ridden, 2)
	ridden.set_input_override(0.0, false, -0.3, true)  # braking, or it drifts over the block
	var on_a_head: Broom = _new_broom()
	var wizard: CharacterBody3D = _add_wizard(on_a_head.position + under_nose)
	var climbing: Broom = _new_broom()
	climbing.linear_velocity = Vector3.UP * climbing.data.vertical_speed
	var top: float = climbing.position.y
	await _until(func() -> bool: return empty.is_anchored() and climbing.position.y < top - 1.0)
	_equal([empty.is_anchored(), ridden.is_anchored()], [true, false],
			"held up by a prop, an empty broom anchors and one with riders does not")
	_equal([climbing.position.y < top - 1.0, climbing.is_anchored()], [true, false],
			"one that loses its riders in a climb comes down without anchoring in the air")
	prop.free()
	empty.break_anchor()
	var rest: float = empty.position.y
	await _until(func() -> bool: return empty.is_anchored() or empty.position.y < rest - 1.0)
	_equal([empty.position.y < rest - 1.0, empty.is_anchored()], [true, false],
			"with the prop gone and its anchor broken, the empty broom goes down again")
	var head: float = on_a_head.position.y
	_equal([head > 18.5, on_a_head.is_anchored()], [true, false], "nor does it anchor on a wizard's head")
	wizard.position.x += 5.0
	await _until(func() -> bool: return on_a_head.position.y < head - 1.0)
	_equal(on_a_head.position.y < head - 1.0, true, "and it goes on down when the wizard walks away")


func _add_wizard(place: Vector3) -> CharacterBody3D:
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = CapsuleShape3D.new()
	var wizard: CharacterBody3D = CharacterBody3D.new()
	wizard.collision_layer = 2
	wizard.position = place
	wizard.add_child(shape)
	root.add_child(wizard)
	return wizard


func _the_shield_takes_a_crash_in_front() -> void:
	var crashes: Array[Array] = [[], [], []]
	for index: int in 3:
		var broom: Broom = _new_broom()
		_fill(broom, 2)
		var way: Vector3 = Vector3.RIGHT if index == 1 else Vector3.FORWARD
		_add_wall(broom.position + way * 4.0)
		broom.impact_wobble.connect(func(_speed: float) -> void: crashes[index].append("wobble"))
		broom.get_shield().blocked.connect(func(_speed: float) -> void: crashes[index].append("blocked"))
		if index < 2:
			broom.get_shield().raise()
		broom.linear_velocity = way * SPEED
	await _until(func() -> bool: return crashes.all(func(seen: Array) -> bool: return not seen.is_empty()))
	_equal(crashes.map(func(seen: Array) -> Variant: return seen.front()), ["blocked", "wobble", "wobble"],
			"the shield takes a crash in front, not one from the side, and without it the broom wobbles")


## GDD 3.2: a magnet pulls into the seat, and outside it there is only inertia.
func _a_crash_throws_who_is_out_of_the_seat() -> void:
	var brooms: Array[Broom] = [_new_broom(), _new_broom()]
	var anchors: Array[SeatAnchor] = []
	var thrown_m: float = 0.0
	for broom: Broom in brooms:
		broom.freeze = true
		broom.linear_velocity = Vector3.FORWARD * SPEED
		var wizard: Node3D = Node3D.new()
		root.add_child(wizard)
		anchors.append(SeatAnchor.hold(wizard, broom, 0))
		anchors.back().slide_to(1)
	for tick: int in 90:  # sooner than the slide gives up by itself
		await physics_frame
		if tick == 10:
			brooms[1].linear_velocity = Vector3.ZERO
		thrown_m = maxf(thrown_m, anchors[0].position.z - anchors[1].position.z)
	_equal(thrown_m > 0.15, true, "a crash throws a sliding wizard forward (%.2f m)" % thrown_m)
	_equal(anchors.map(func(anchor: SeatAnchor) -> bool:
		return anchor.is_home() and anchor.position == Vector3.ZERO), [true, true], "and the magnet brings it home")


func _four_climb_like_two() -> void:
	var brooms: Array[Broom] = [_new_broom(), _new_broom()]
	_fill(brooms[0], 2)
	_fill(brooms[1], 4)
	for broom: Broom in brooms:
		broom.set_input_override(0.0, false, 1.0)
	await create_timer(1.5).timeout
	var climbed: Array = brooms.map(func(broom: Broom) -> float: return broom.position.y - 20.0)
	_equal([climbed[0] > 2.0, absf(climbed[1] - climbed[0]) < 0.05], [true, true],
			"a broom with four climbs like one with two")


## Regression (host flicker at the map edge, ring 2 -> 3): roll was measured
## as atan2(basis.x.y, basis.x.x), only true pointing north (-Z). Heading
## east/south the measure flips sign at roll 0 and the stabilizer went
## bang-bang: sustained 15 Hz roll oscillation, 5-13 degrees, no contact.
## Crewed, braked, no input: after settling the roll must stay put.
func _hovering_east_or_south_does_not_shake() -> void:
	var brooms: Array[Broom] = []
	for heading: float in [-PI / 2.0, PI]:  # east, then south
		var broom: Broom = _new_broom()
		broom.freeze = true
		broom.rotation = Vector3(0.0, heading, 0.0)
		_fill(broom, 2)
		broom.set_input_override(0.0, false, 0.0, true)
		broom.freeze = false
		brooms.append(broom)
	for tick: int in 60:  # settle
		await physics_frame
	var low: Array[float] = [INF, INF]
	var high: Array[float] = [-INF, -INF]
	for tick: int in 180:  # 3 s of physics
		await physics_frame
		for index: int in brooms.size():
			var basis_now: Basis = brooms[index].global_transform.basis
			var roll: float = atan2(basis_now.x.y, basis_now.y.y)
			low[index] = minf(low[index], roll)
			high[index] = maxf(high[index], roll)
	var ranges: Array[float] = [rad_to_deg(high[0] - low[0]),
			rad_to_deg(high[1] - low[1])]
	_equal([ranges[0] < 1.0, ranges[1] < 1.0], [true, true],
			"hovering east/south, the roll stays put (east %.2f deg, south %.2f deg)"
				% [ranges[0], ranges[1]])


func _greedy_wizard() -> Node:
	var input: InputSnapshot = InputSnapshot.new()
	input.name = &"PlayerInput"
	input.seat_yaw_axis = 1.0
	input.seat_alt_axis = 1.0
	input.seat_turbo_held = true
	input.seat_brake_held = true
	var wizard: Node = Node.new()
	wizard.add_child(input)
	root.add_child(wizard)
	return wizard


func _obeyed(broom: Broom, wizard: Node) -> Array:
	var crew: BroomCrew = broom.get_crew()
	var parts: Dictionary[String, bool] = {
		"yaw": crew.read_yaw_axis() != 0.0,
		"throttle": crew.read_throttle(true) > 0.0,
		"turbo": crew.read_turbo_requested(),
		"altitude": crew.read_alt_axis() != 0.0,
		"brake": crew.read_brake(),
		"winch": crew.can_use(wizard, &"winch"),
		"shield": crew.can_use(wizard, &"shield"),
		"bait": crew.can_use(wizard, &"bait"),
		"horn": crew.can_use(wizard, &"horn"),
	}
	return parts.keys().filter(func(part: String) -> bool: return parts[part])
