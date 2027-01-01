extends GustGamesCheck # seconds: 66 # green: ^CROSSING SUMMARY: [1-9][0-9]* passed, 0 failed
## Two players on the way to the island, then a third who enters late, and all see the same: a
## ring pushes them, debris rocks them, clouds blow them aside, the winch takes a balloon chest.
## Intent: docs/PROGRESS.md M2.11 ("anéis de corrente que impulsionam quem alinha, destroços
## giratórios com colisão que balança/derruba chapéu, baús em balão pescáveis pelo guincho e
## rajadas telegrafadas (aviso visual/sonoro antes da força) - sem embaralhar controles"),
## docs/CONTRACTS.md 4 for wind_resistance.
## Run: godot --headless --path . --script res://tests/crossing_check.gd

const LATE: int = 2
## The number of a room whose first night has a chest out of the wind on a leg of its own.
const ROOM: int = 4
const FIRST_RING: int = 0
## Within ring_align_deg of straight, and far beyond it.
const CROOKED: float = deg_to_rad(40.0)
## How far from the ring a flight through it begins and ends.
const RUN_M: float = 8.0
## m/s that the push of a ring adds at least, and how much two flights alike differ.
const PUSHED: float = 1.5
const ALIKE: float = 0.5
const TO_DEBRIS_M: float = 9.0
const TO_CHEST_M: float = 7.0
## It bobs 0.25 m to each side of its place.
const ON_ITS_BALLOON_M: float = 0.6


func _play() -> void:
	_net.world_seed = ROOM
	await _enter_with(2)
	await _is_the_same_everywhere("the first night")
	_tap(PILOT, KEY_E)
	await _all_show("seats", [PILOT, NOBODY], "the pilot in front")
	_tap(OPERATOR, KEY_E)
	await _all_show("seats", [PILOT, OPERATOR], "the operator behind")
	await _take_off()
	await _a_ring_pushes_who_lines_up()
	await _a_gust_is_announced_and_then_blows()
	await _the_winch_takes_a_chest()
	await _debris_rocks_them_and_takes_the_hats()
	await _enter_with(3)
	await _is_the_same_everywhere("who enters late")
	var first: Vector3 = _shown.shown_by(PILOT, "debris_at")[0]
	_game.start_night(1, 2)
	var has_moved: Callable = func() -> bool: return _shown.all_show("debris_at").all(
			func(places: Array) -> bool: return places[0].distance_to(first) > 1.0)
	await _until(has_moved)
	_equal(has_moved.call(), true, "the next night has it all in other places")
	await _is_the_same_everywhere("the next night")
	await _all_show("balloons", [true, true], "with all its chests again")
	await _close_room()
	_finish("CROSSING")


## The debris turns around its own middle, which stays.
func _is_the_same_everywhere(when: String) -> void:
	var is_same: Callable = func() -> bool:
		return ["debris_at", "gusts_at"].all(func(what: String) -> bool:
			return _shown.all_show(what).all(func(places: Array) -> bool:
				var hosts: Array = _shown.shown_by(PILOT, what)
				return not places.is_empty() and places.size() == hosts.size() and range(places.size()).all(
						func(index: int) -> bool: return places[index].distance_to(hosts[index]) < 0.01)))
	await _until(is_same)
	_equal(is_same.call(), true, "%s: debris and clouds are in the same places in every game" % when)
	await _all_show("balloons", _shown.shown_by(PILOT, "balloons"), "with the same chests on balloons")


func _a_ring_pushes_who_lines_up() -> void:
	_press(OPERATOR, KEY_CTRL, false)
	_press(PILOT, KEY_W, true)
	var there: Array = await _through_the_ring(0.0)
	var crooked: Array = await _through_the_ring(CROOKED)
	var back: Array = await _through_the_ring(PI)
	await _a_push_stays_behind()
	_press(PILOT, KEY_W, false)
	_press(OPERATOR, KEY_CTRL, true)
	_equal([there[0] - crooked[0] > PUSHED, there[1]], [true, 2],
			"every game shows the ring push who goes straight through it (%.1f m/s, crooked %.1f)"
			% [there[0], crooked[0]])
	_equal(crooked[1], 0, "and nobody who goes through it crooked")
	_equal([absf(back[0] - there[0]) < ALIKE, back[1]], [true, 2], "and it pushes them home the same way")


## The most speed that every game showed, and how many games showed the wind behind them.
func _through_the_ring(turn: float) -> Array:
	var ring: Vector3 = _route.to_global(_route.data.ring_offsets()[FIRST_RING])
	var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, turn)
	await _all_show("rushes", false, "no wind behind them yet")
	var start: Vector3 = ring - way * RUN_M
	await _set_off(start, way)
	var tops: Array[float] = [0.0, 0.0]
	var rushed: Dictionary[int, bool] = {}
	await _until(func() -> bool:
		for viewer: int in 2:
			tops[viewer] = maxf(tops[viewer], _shown.shown_by(viewer, "speed"))
			if _shown.shown_by(viewer, "rushes"):
				rushed[viewer] = true
		return _broom_shown().all(func(at: Vector3) -> bool: return (at - ring).dot(way) > RUN_M))
	return [tops.min(), rushed.size()]


## Turning back halfway, or falling, brings the broom home in the middle of a push.
func _a_push_stays_behind() -> void:
	await _all_show("rushes", false, "no wind behind them yet")
	var ring: Vector3 = _route.to_global(_route.data.ring_offsets()[FIRST_RING])
	await _set_off(ring - Vector3.FORWARD * RUN_M, Vector3.FORWARD)
	await _until(func() -> bool: return _shown.shown_by(PILOT, "rushes"))
	_arena.place(_probe.broom(), _route.global_position + Vector3.UP, BodySnapshot.Move.LAID_OUT)
	await _ticks(5)
	_equal(_shown.shown_by(PILOT, "rushes"), false, "whoever is brought back home leaves the push behind")


## In the air there, already as fast as the pilot's key makes it. It waits for every game to
## show it there: a slow one would still show the last place while the flight is under way.
func _set_off(there: Vector3, way: Vector3) -> void:
	var broom: Broom = _probe.broom()
	_arena.place(broom, there, BodySnapshot.Move.LAID_OUT, Basis.looking_at(way))
	broom.freeze = true
	await _see_the_broom_near(there)
	broom.freeze = false
	broom.linear_velocity = way * broom.data.cruise_speed


func _a_gust_is_announced_and_then_blows() -> void:
	var usual: BroomData = _probe.broom().data
	var gust: Gust = _shown.gusts()[0] as Gust
	var light_m: float = await _blown_aside("a simple broom", gust)
	_equal(light_m > BLOWN_M, true, "then the wind takes it along in every game (%.1f m)" % light_m)
	_probe.broom().data = load("res://data/brooms/caravel_broom.tres") as BroomData
	var heavy_m: float = await _blown_aside("one that resists the wind", gust)
	_equal(heavy_m < light_m * 0.5, true, "which is moved much less (%.1f m)" % heavy_m)
	_probe.broom().data = usual


func _the_winch_takes_a_chest() -> void:
	await _all_show("balloons", [true, true], "both chests hang from their balloons")
	var index: int = _still_chest()
	var spot: Vector3 = _shown.chests()[index].global_position
	var beside: Vector3 = spot.move_toward(_middle_near(spot), TO_CHEST_M)
	_arena.place(_probe.broom(), beside, BodySnapshot.Move.LAID_OUT)
	await _see_the_broom_near(beside)
	_aim(OPERATOR, spot)
	await _until(func() -> bool: return _shown.shown_by(OPERATOR, "aims"))
	_probe.click.rpc_id(_net.peer_at(OPERATOR))
	await _all_show("hook", Winch.State.CAUGHT, "the winch reaches the chest from beside the way")
	await _all_show("balloons", [index != 0, index != 1], "and its balloon pops in every game")
	await _wait(1.0)
	_equal(_shown.chests()[index].worth(), 35, "the chest is whole on the hook")
	_probe.click.rpc_id(_net.peer_at(OPERATOR))
	await _all_show("hook", Winch.State.STOWED, "let go of over the abyss")
	await _all_show("balloons", [true, true], "it hangs from a balloon again")
	var is_back: Callable = func() -> bool: return _shown.all_show("chests_at").all(
			func(places: Array) -> bool: return places[index].distance_to(spot) < ON_ITS_BALLOON_M)
	await _until(is_back)
	_equal(is_back.call(), true, "where it was, in every game")


## Out of every wind, so that the broom waits beside it.
func _still_chest() -> int:
	var chests: Array[LootItem] = _shown.chests()
	return range(chests.size()).filter(func(index: int) -> bool:
		return _shown.gusts().all(func(gust: Node3D) -> bool:
			return chests[index].global_position.distance_to(gust.global_position) > _route.data.gust_reach_m))[0]


## The middle of the leg that is nearest to there.
func _middle_near(there: Vector3) -> Vector3:
	var rings: Array[Vector3] = _route.data.ring_offsets()
	var nearest: Vector3 = Vector3.INF
	for leg: int in rings.size() - 1:
		var middle: Vector3 = _route.to_global(rings[leg].lerp(rings[leg + 1], 0.5))
		if there.distance_to(middle) < there.distance_to(nearest):
			nearest = middle
	return nearest


func _debris_rocks_them_and_takes_the_hats() -> void:
	_equal([_probe.all_show("hits"), _hats()], [[[], []], 4], "nothing rocked them so far")
	var piece: Vector3 = _shown.shown_by(PILOT, "debris_at")[0]
	_press(OPERATOR, KEY_CTRL, false)
	_press(PILOT, KEY_W, true)
	await _set_off(piece - Vector3.FORWARD * TO_DEBRIS_M, Vector3.FORWARD)
	await _until(func() -> bool: return _hats() == 0)
	_press(PILOT, KEY_W, false)
	_press(OPERATOR, KEY_CTRL, true)
	_equal([_probe.all_show("hits").all(func(hits: Array) -> bool: return hits[0] == "wobble"), _hats()],
			[true, 0], "debris rocks the broom and both lose their hats, in every game")
	await _all_show("seats", [PILOT, OPERATOR], "and stay on it")


## Of the two of them, in both games.
func _hats() -> int:
	return _probe.count(PILOT, "hat", true) + _probe.count(OPERATOR, "hat", true)
