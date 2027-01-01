extends BroomYardCheck # seconds: 22 # green: ^BROOM PULLS SUMMARY: [1-9][0-9]* passed, 0 failed
## Two riders pull one broom: opposed diagonals and split cardinals, on real physics.
## Intent: the headless tests that docs/PROGRESS.md M2.0a lists. Two axes together make
## the four straight ways and one alone never does, cancelling hovers without a spiral,
## harmony gives the turbo and disharmony costs nothing but speed, one alone on the turbo
## speeds up without spending it, and changing the flight lets no held key through.
## Run: godot --headless --path . --script res://tests/broom_pulls_check.gd

const DIAGONAL: BroomData.Flight = BroomData.Flight.DIAGONAL
const SPLIT: BroomData.Flight = BroomData.Flight.SPLIT
const NOTHING: Vector2 = Vector2.ZERO
const W: Vector2 = Vector2(0.0, 1.0)
const A: Vector2 = Vector2(-1.0, 0.0)
const S: Vector2 = Vector2(0.0, -1.0)
const D: Vector2 = Vector2(1.0, 0.0)
## What the front hand, the back hand and the broom do, the last as [climbs, turns right].
const DIAGONAL_FLIGHTS: Array[Array] = [
	[W, W, [1, 0]], [S, S, [-1, 0]], [W, S, [0, -1]], [S, W, [0, 1]], [A, A, [0, -1]], [D, D, [0, 1]],
	[W, NOTHING, [1, -1]], [A, NOTHING, [1, -1]], [S, NOTHING, [-1, 1]], [D, NOTHING, [-1, 1]],
	[NOTHING, W, [1, 1]], [NOTHING, D, [1, 1]], [NOTHING, S, [-1, -1]], [NOTHING, A, [-1, -1]],
]
const SPLIT_FLIGHTS: Array[Array] = [
	[W, NOTHING, [1, 0]], [A, NOTHING, [0, -1]], [NOTHING, S, [-1, 0]], [NOTHING, D, [0, 1]],
	[W, D, [1, 1]], [A, S, [-1, -1]],
]
## Slower than this counts as not at all (m/s and rad/s). A broom that nobody pulls
## sinks at 0.35.
const STILL: float = 0.25
const SETTLE_S: float = 1.5


func _run() -> void:
	await _flies("diagonals", DIAGONAL, DIAGONAL_FLIGHTS)
	await _flies("split cardinals", SPLIT, SPLIT_FLIGHTS)
	await _cancelling_hovers()
	await _harmony_gives_the_turbo()
	await _one_alone_on_the_turbo_cruises()
	await _a_new_flight_waits_for_free_hands()
	_finish("BROOM PULLS")


func _flies(what: String, flight: BroomData.Flight, flights: Array[Array]) -> void:
	var brooms: Array[Broom] = []
	for hands: Array in flights:
		brooms.append(_new_ridden(flight, hands[0], hands[1]))
	await create_timer(SETTLE_S).timeout
	var seen: Array = brooms.map(func(broom: Broom) -> Array:
		return [_way(broom.linear_velocity.y), _way(-broom.angular_velocity.y)])
	_equal(seen, flights.map(func(hands: Array) -> Array: return hands[2]),
			"%s: the broom goes where the two hands add up" % what)


## One hand across its own diagonal, or the two halves of a split cross against each other.
func _cancelling_hovers() -> void:
	var held: Array[Broom] = [_new_ridden(DIAGONAL, W + D, NOTHING), _new_ridden(DIAGONAL, W + D, W + A),
			_new_ridden(SPLIT, W, S), _new_ridden(SPLIT, A, D)]
	var adrift: Broom = _new_ridden(DIAGONAL, NOTHING, NOTHING)
	for broom: Broom in held:
		broom.linear_velocity = Vector3.FORWARD * 8.0
		broom.angular_velocity = Vector3(0.0, 1.5, 1.5)
	await create_timer(3.0).timeout
	var before: Array = held.map(func(broom: Broom) -> Vector3: return broom.global_position)
	var worst_tilt: float = 0.0
	for tick: int in 300:
		await physics_frame
		for broom: Broom in held:
			worst_tilt = maxf(worst_tilt, broom.global_basis.y.angle_to(Vector3.UP))
	var moved: Array = range(held.size()).map(func(index: int) -> float:
		return (held[index].global_position - before[index]).length())
	_equal([moved.max() < 0.3, worst_tilt > 0.03, worst_tilt < 0.2], [true, true, true],
			"hands that cancel out hold the broom, which rocks and never spins (%.2f m, %.2f rad)" % [
			moved.max(), worst_tilt])
	_equal([adrift.linear_velocity.y < -0.2, adrift.linear_velocity.y > -0.6,
			adrift.linear_velocity.length() > 1.0], [true, true, true],
			"and with nobody pulling it drifts on and comes down slowly")


func _harmony_gives_the_turbo() -> void:
	var together: Array[Broom] = [_new_ridden(DIAGONAL, W, W, [true, true]),
			_new_ridden(DIAGONAL, NOTHING, NOTHING, [true, true]), _new_ridden(SPLIT, W, NOTHING, [true, true])]
	var apart: Array[Broom] = [_new_ridden(DIAGONAL, W, W, [true, false]),
			_new_ridden(DIAGONAL, W, NOTHING, [true, true]), _new_ridden(SPLIT, W, D, [true, true])]
	await create_timer(SETTLE_S).timeout
	_equal(together.map(func(broom: Broom) -> bool: return broom.is_turbo_active() and _pace(broom) > 4.0),
			[true, true, true], "both on the turbo and one straight way: it goes")
	_equal(apart.map(func(broom: Broom) -> bool: return broom.is_turbo_active()), [false, false, false],
			"one alone on the turbo, or a crooked way: it does not")
	_equal(apart.map(func(broom: Broom) -> Array:
		return [_pace(broom) > 1.0, _way(broom.linear_velocity.y), broom.get_turbo_charge(), broom.is_wobbling()]),
			[[true, 1, 1.0, false], [true, 1, 1.0, false], [true, 1, 1.0, false]],
			"which costs speed and nothing else")


## GDD 3.2: W and S pull here, so the throttle is the key of the turbo, held by either one.
func _one_alone_on_the_turbo_cruises() -> void:
	var brooms: Array[Broom] = []
	for flight: BroomData.Flight in [DIAGONAL, SPLIT]:
		brooms.append(_new_ridden(flight, NOTHING, NOTHING, [true, false]))
		brooms.append(_new_ridden(flight, NOTHING, NOTHING, [false, true]))
	await create_timer(SETTLE_S).timeout
	_equal(brooms.map(func(broom: Broom) -> Array:
		return [_outruns_a_walk(broom), broom.get_propulsion_state(), broom.get_turbo_charge()]),
			[[true, &"cruise", 1.0], [true, &"cruise", 1.0], [true, &"cruise", 1.0], [true, &"cruise", 1.0]],
			"one alone on the turbo outruns a walk and spends nothing")


## CONTRACTS 2.3: what was held while the controls changed counts once it was let go.
func _a_new_flight_waits_for_free_hands() -> void:
	var stayed: Array[bool] = []
	var obeyed: Array[bool] = []
	for flight: BroomData.Flight in [DIAGONAL, SPLIT, BroomData.Flight.CLASSIC]:
		var before: BroomData.Flight = (flight + 2) % 3 as BroomData.Flight
		var broom: Broom = _new_ridden(before, NOTHING, NOTHING)
		broom.engage_anchor()
		_equal(broom.set_group_size(2, flight), true, "landed, the broom takes flight %d" % (flight + 1))
		broom.set_group_size(2, before)
		_hold(broom, [W, W])
		broom.set_group_size(2, flight)
		await _ticks(30)
		stayed.append(broom.is_anchored())
		_hold(broom, [NOTHING, NOTHING])
		await _ticks(4)
		_hold(broom, [W, W])
		await _ticks(30)
		obeyed.append(not broom.is_anchored())
		_equal(broom.set_group_size(2, before), false, "and not another one in the air")
	_equal([stayed, obeyed], [[true, true, true], [true, true, true]],
			"held through the change, a key does nothing until it is pressed again")


func _new_ridden(flight: BroomData.Flight, front: Vector2, back: Vector2,
		turbo: Array[bool] = [false, false]) -> Broom:
	var broom: Broom = _new_broom()
	broom.set_group_size(2, flight)
	for seat: int in 2:
		var input: InputSnapshot = InputSnapshot.new()
		input.name = &"PlayerInput"
		input.seat_turbo_held = turbo[seat]
		var rider: Node = Node.new()
		rider.add_child(input)
		root.add_child(rider)
		broom.claim_seat(rider, seat)
	_hold(broom, [front, back])
	return broom


func _hold(broom: Broom, hands: Array[Vector2]) -> void:
	for seat: int in hands.size():
		var input: InputSnapshot = broom.get_crew().occupant_of(seat).get_node(^"PlayerInput") as InputSnapshot
		input.seat_yaw_axis = hands[seat].x
		input.seat_alt_axis = hands[seat].y


func _way(speed: float) -> int:
	return 0 if absf(speed) < STILL else int(signf(speed))
