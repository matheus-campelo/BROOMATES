extends BroomGamesCheck # seconds: 156 # green: ^EXPEDITION SUMMARY: [1-9][0-9]* passed, 0 failed
## Two players fly the trip of the night, out to the island and back, and close it.
## Intent: docs/PROGRESS.md M2.3 "grupo spawna na Ilha-Base, voa ate a ilha, pousa com
## ancora automatica e volta; travessia de 45-60s com aneis de corrente", and
## docs/GDD.md 4.2 for an island that every game builds alike from the seed, and another one
## each night (M3.1), 2.2 for the Arcane Storm that comes with the raid and for the sale that
## closes the night at home. M2.9 for whoever falls on the way: "ou reaparece na
## vassoura".
## Run: godot --headless --path . --script res://tests/expedition_check.gd

const CLIMBER: int = OPERATOR
const LATE: int = 2
## Of the 8 minutes of GDD 2.2.
const HALF_RAID_S: float = 240.0
## The light of the sky, 0.42 in market_env.tres and 0.1 in blackout_env.tres:
## the storm takes the first 0.35 of the way to the second (issue 84).
const DAYLIGHT: float = 0.42
const STORMY: float = 0.31
## From the middle of the pad of the island, towards home.
const BY_THE_EDGE: Vector3 = Vector3(-3.3, 0.1, 6.0)
const OFF_THE_EDGE: Vector3 = Vector3(-3.3, 0.1, 16.0)
## The number of a room whose first market is short and some of the next ones are longer.
const ROOM: int = 4

var _game: GameManagerNode
var _route: Route
var _phases: Array[StringName] = []
## The ring that is lit when a crossing starts, and after each one the broom goes through.
var _lit: Array[int] = []


func _new_probe() -> WinchProbe:
	return SaleProbe.new()


func _play() -> void:
	_game = root.get_node(^"GameManager") as GameManagerNode
	_net.world_seed = ROOM
	await _enter_with(2)
	_route = current_scene.get_node(^"Route") as Route
	_route.ring_passed.connect(func(_index: int, _broom: Node3D) -> void: _lit.append(_next_ring()))
	_game.phase_changed.connect(func(phase: StringName) -> void: _phases.append(phase))
	await _they_board()
	await _they_cross_to_the_island()
	await _the_storm_is_on_its_way()
	await _a_third_finds_them_at_the_island()
	await _they_come_home()
	await _the_night_ends_at_the_counter()
	_nobody_is_brought_back_from_the_market()
	await _close_room()
	_finish("EXPEDITION")


func _they_board() -> void:
	await _all_show("anchored", true, "the broom waits on its pad at home")
	_tap(PILOT, KEY_E)
	await _all_show("seats", [PILOT, -1], "the pilot in front")
	_tap(CLIMBER, KEY_E)
	await _all_show("seats", [PILOT, CLIMBER], "the climber behind")


func _they_cross_to_the_island() -> void:
	await _cross(_ring_places(), _route.island, true)
	_equal(_lit, [0, 1, 2, 3, 4, -1], "one ring after the other leads them there")
	_equal([_phases, _all_in(_route.island)], [[GameManagerNode.EXPEDITION], true],
			"the night has begun and both are on the island")
	await _all_show("market", _market_of_the_host(), "which is the same one in both games")


func _the_storm_is_on_its_way() -> void:
	for slot: int in [PILOT, CLIMBER]:
		await _shows(slot, "objective", "Tempestade Arcana em 7:")
	await _all_show("daylight", DAYLIGHT, "in the light of the island")
	_game._physics_process(float(_game.get(&"_storm_s")) - HALF_RAID_S)
	await _all_show("news", RadioFenda.HALFWAY, "every radio says that half of the raid is gone")
	_game._physics_process(_route.data.raid_s)
	for slot: int in [PILOT, CLIMBER]:
		await _shows(slot, "objective", "A tempestade chegou")
	await _all_show("daylight", STORMY, "and it is as dark in both games")


## Who enters now lands where the group is, and whoever falls off the island comes back
## to the broom there.
func _a_third_finds_them_at_the_island() -> void:
	await _enter_with(3)
	await _until(func() -> bool: return _route.island.holds(_probe.own_place(LATE)))
	_equal(_route.island.holds(_probe.own_place(LATE)), true, "who enters later enters on the island")
	await _shows(LATE, "objective", "A tempestade chegou")
	await _all_show("daylight", STORMY, "in the dark of the storm")
	await _all_show("market", _market_of_the_host(), "to the same island")
	await _stand(LATE, _route.island.to_global(BY_THE_EDGE))
	await _wait(1.0)
	_probe.stand_at.rpc_id(_net.peer_at(LATE), _route.island.to_global(OFF_THE_EDGE))
	await _all_show("open_hats", [LATE], "who falls off it opens the hat")
	var fell_m: float = _route.island.global_position.y - _probe.own_place(LATE).y
	_equal(fell_m < 3.0, true, "right under its edge, high above home (%.1f m)" % fell_m)
	await _all_show("seats", [PILOT, CLIMBER, LATE], "and comes back to the broom",
			RescueSync.RESCUE_SEC + WAIT_SEC)
	_equal(_all_in(_route.island), true, "which is still on the island")
	_tap(LATE, KEY_E)
	await _all_show("seats", [PILOT, CLIMBER, -1], "and gets off")


## The third stays behind, and is brought along.
func _they_come_home() -> void:
	var home: Haven = current_scene.get_node(^"HubIsland") as Haven
	var places: Array[Vector3] = _ring_places()
	places.reverse()
	await _cross(places, home, false)
	_equal(_lit, [4, 3, 2, 1, 0, -1], "the same rings lead them back")
	await _until(func() -> bool: return _all_in(home))
	_equal(_all_in(home), true, "everybody is at home, the one who stayed behind too")
	_equal([_phases.slice(1), _game.night], [[GameManagerNode.SETTLEMENT], 1],
			"and the night waits for them to close its sale")
	await _all_show("objective", "Fechem a venda no balcão da Guilda", "which every game asks for")


## GDD 3.6: in a flight this level the pilot turns and speeds up, while the climber seldom
## has anything to do.
func _the_night_ends_at_the_counter() -> void:
	await _fly([_pad() + Vector3(0.0, 9.0, -30.0)], PILOT, CLIMBER)
	_press(CLIMBER, KEY_CTRL, false)
	_press(PILOT, KEY_W, true)
	for slot: int in [PILOT, CLIMBER, LATE]:
		await _shows(slot, "denied", "Fechem a venda no balcão da Guilda antes de sair")
	_press(PILOT, KEY_W, false)
	# Without the brake it drifts off the island, which begins the trip of the next night.
	_press(CLIMBER, KEY_CTRL, true)
	_equal([_game.phase, _game.night], [GameManagerNode.SETTLEMENT, 1], "nobody leaves before that")
	var counter: SaleCounter = (_probe as SaleProbe).desk()
	await _tap(LATE, KEY_E)
	await _all_show("seats", [PILOT, CLIMBER, NOBODY], "the passenger gets off")
	await _put_at(LATE, counter.sale_point)
	var first_island: Array = _market_of_the_host()
	await _shows(LATE, "prompt", "[E] Fechar a venda e a noite · 0 moedas")
	await _press_twice(LATE)
	await _all_show("objective", "", "and closes it")
	_equal([_game.phase, _game.night], [GameManagerNode.PREPARATION, 2], "the next night waits for them")
	_equal(_market_of_the_host() != first_island, true, "with an island of its own")
	await _all_show("market", _market_of_the_host(), "the same one in every game")
	_press(LATE, KEY_G, true)
	for slot: int in [PILOT, CLIMBER, LATE]:
		await _shows(slot, "stamps", "PASSAGEIRO CLANDESTINO · Aprendiz 2")
	_press(LATE, KEY_G, false)


## Bug: the arena knew only the island of the first night, and brought back whatever stood in
## a part of the market that the first one did not have.
func _nobody_is_brought_back_from_the_market() -> void:
	var arena: GreyboxArena = current_scene.get_node(^"GreyboxArena") as GreyboxArena
	var cut_short: Array[int] = []
	for more: int in 10:
		_game.start_night(1, 3)
		if not _market_of_the_host().all(arena.is_position_inside_bounds):
			cut_short.append(_game.nights)
	_equal(cut_short, [], "on each of the next ten nights, whoever is in the market may stay")


## Over the rings, and down on the pad there, timed from one anchor to the other.
func _cross(rings: Array[Vector3], there: Haven, with_turbo: bool) -> void:
	var ticks: Array[int] = [0, 0]
	var broom: Broom = _probe.broom()
	_lit = [_next_ring()]
	broom.anchor_released.connect(func() -> void: ticks[0] = Engine.get_physics_frames(), CONNECT_ONE_SHOT)
	broom.anchor_engaged.connect(func() -> void: ticks[1] = Engine.get_physics_frames(), CONNECT_ONE_SHOT)
	var pad: Vector3 = _route.global_position if there != _route.island else there.global_position
	await _fly(rings + ([pad + Vector3.UP * 3.0] as Array[Vector3]), PILOT, CLIMBER, 90.0,
			with_turbo)
	await _land(CLIMBER)
	_press(CLIMBER, KEY_CTRL, false)
	_equal(there.holds(broom.global_position), true, "the broom anchors by itself on the pad there")
	var seconds: float = float(ticks[1] - ticks[0]) / Engine.physics_ticks_per_second
	_equal(seconds >= 45.0 and seconds <= 60.0, true, "the crossing takes 45 to 60 s %s the turbo (%.1f)" % [
			"with" if with_turbo else "without", seconds])


func _next_ring() -> int:
	return (_route.get_node(^"Rings") as RingSequence).get_next_ring_index()


func _ring_places() -> Array[Vector3]:
	var places: Array[Vector3] = []
	for offset: Vector3 in _route.data.ring_offsets():
		places.append(_route.to_global(offset))
	return places


func _market_of_the_host() -> Array:
	return (_probe as SaleProbe).market()


func _all_in(there: Haven) -> bool:
	return _probe.players().all(func(slot: int) -> bool: return there.holds(_probe.own_place(slot)))
