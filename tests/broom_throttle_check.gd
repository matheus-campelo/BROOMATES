extends BroomYardCheck # seconds: 24 # green: ^BROOM THROTTLE SUMMARY: [1-9][0-9]* passed, 0 failed
## The throttle of the broom, with the keys and the sticks that the players hold.
## Intent: docs/GDD.md 3.2 and docs/PROGRESS.md M2.22. Holding it flies faster than a walk
## and neither spends the turbo nor looks like it, on every broom; letting go drifts and
## lands without a button; the brake is stronger; and whoever trains alone, who climbs with
## that key, speeds up by going high.
## Run: godot --headless --path . --script res://tests/broom_throttle_check.gd

const BROOMS: Array[BroomData] = [
	preload("res://data/brooms/apprentice_broom.tres"),
	preload("res://data/brooms/reinforced_broom.tres"),
	preload("res://data/brooms/caravel_broom.tres"),
	preload("res://data/brooms/turbo_broom.tres"),
]
const EFFECTS: PackedScene = preload("res://scenes/vfx/vfx_director.tscn")
const SPEED_UP_TICKS: int = 90  # 1.5 s
const LAND_TICKS: int = 180  # 3 s
## Past the 0.2 that a stick may be off its middle, this is half of the way.
const HALF_STICK: float = -0.6


func _run() -> void:
	await _holding_it_outruns_a_walk_and_letting_go_lands()
	await _a_stick_gives_as_much_as_it_is_tilted()
	await _alone_going_high_is_the_throttle()
	_finish("BROOM THROTTLE")


func _holding_it_outruns_a_walk_and_letting_go_lands() -> void:
	var brooms: Array[Broom] = []
	for data: BroomData in BROOMS:
		brooms.append(_new_ridden([0, 1], data))
		_add_floor(brooms.back(), 0.6)
	var knocks: Array[float] = _knocks_of(brooms)
	press_key(KEY_W, true)
	await _ticks(SPEED_UP_TICKS)
	_equal(brooms.map(_how_it_flies), [[true, &"cruise", 1.0], [true, &"cruise", 1.0], [true, &"cruise", 1.0],
			[true, &"cruise", 1.0]], "with W every broom outruns a walk in 1.5 s, on no turbo (%s m/s)" % [
			brooms.map(_pace)])
	press_key(KEY_W, false)
	await _ticks(LAND_TICKS)
	_equal([brooms.map(func(broom: Broom) -> bool: return broom.is_anchored()), knocks],
			[[true, true, true, true], []], "and lands by itself in 3 s without a knock when they let go")


func _a_stick_gives_as_much_as_it_is_tilted() -> void:
	var broom: Broom = _new_ridden([0, 1])
	var effects: VfxDirector = EFFECTS.instantiate() as VfxDirector
	root.add_child(effects)
	effects.bind_broom(broom)
	var paces: Array[float] = []
	for tilt: float in [HALF_STICK, -1.0]:
		tilt_pad(JOY_AXIS_LEFT_Y, tilt)
		await _ticks(SPEED_UP_TICKS * 2)
		paces.append(_pace(broom))
	_equal([absf(paces[0] - 3.8) < 0.2, _outruns_a_walk(broom)], [true, true],
			"half a stick flies at half throttle, a full one outruns a walk (%s m/s)" % [paces])
	_equal((broom.get_node(^"BroomTurbo") as BroomTurbo).speedlines_emitting(), false,
			"without the lines of wind that belong to the turbo")
	press_key(KEY_ENTER, true)
	await _ticks(SPEED_UP_TICKS)
	_equal([broom.get_propulsion_state(), _pace(broom) < 1.0], [&"braking", true],
			"and with the brake of the other seat it is slower than adrift (%.2f m/s)" % _pace(broom))
	press_key(KEY_ENTER, false)
	tilt_pad(JOY_AXIS_LEFT_Y, 0.0)


func _alone_going_high_is_the_throttle() -> void:
	var broom: Broom = _new_ridden([0])
	_add_floor(broom, 5.0)
	var knocks: Array[float] = _knocks_of([broom])
	await _ticks(SPEED_UP_TICKS)
	_equal(_how_it_flies(broom), [true, &"cruise", 1.0], "alone and high, the broom outruns a walk by itself")
	press_key(KEY_S, true)
	await _until(func() -> bool: return broom.get_ground_clearance_m() >= 0.0)
	press_key(KEY_S, false)
	await _ticks(SPEED_UP_TICKS)
	_equal(broom.get_propulsion_state(), &"drift", "near the ground it eases to a drift")
	press_key(KEY_S, true)
	await _until(func() -> bool: return broom.get_ground_clearance_m() < 0.9)
	press_key(KEY_S, false)
	await _ticks(LAND_TICKS)
	_equal([broom.is_anchored(), knocks], [true, []], "and lands by itself, without a knock either")


## The seats in order, each with player 1 or 2 of this computer.
func _new_ridden(players: Array[int], data: BroomData = null) -> Broom:
	var broom: Broom = _new_broom(data)
	broom.set_group_size(players.size())
	for player: int in players:
		var rider: BroomDummy = BroomDummy.new(player)
		root.add_child(rider)
		broom.claim_seat(rider)
	return broom


## Level, long and a little ahead: right over it, a broom that has not moved yet anchors.
func _add_floor(broom: Broom, under_m: float) -> void:
	_add_block(broom.position + Vector3(0.0, -under_m - 0.5, -44.0), Vector3(12.0, 1.0, 80.0))


func _knocks_of(brooms: Array[Broom]) -> Array[float]:
	var knocks: Array[float] = []
	for broom: Broom in brooms:
		broom.impact_wobble.connect(knocks.append)
		broom.hard_landing.connect(knocks.append)
	return knocks


func _how_it_flies(broom: Broom) -> Array:
	return [_outruns_a_walk(broom), broom.get_propulsion_state(), broom.get_turbo_charge()]
