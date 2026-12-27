extends LootGamesCheck # order: 56 # green: ^PUZZLES SUMMARY: [1-9][0-9]* passed, 0 failed
## Two players at the puzzles that take a group: the door of the weight plates and the
## seesaw that throws a friend to the high altar, the same in both games.
## Intent: docs/PROGRESS.md M3.10 "placas respondem a magos e a loot pesado empilhado, porta
## fecha no timer sincronizado pelo host; gangorra arremessa o colega até o altar elevado com
## física do host e leitura cômica (sem dano letal)", docs/GDD.md 4.4, docs/CONTRACTS.md 7 for
## what who enters later finds, and what was asked of the module: two players are enough.
## Run: godot --headless --path . --script res://tests/puzzles_check.gd

const HOST: int = 0
const GUEST: int = 1
## A room whose second night has the door, the seesaw and the altar somewhere else.
const ROOM: int = 9
enum { MONITOR, BATTERY, REGISTER }
## 55, 12 and 18 kg: the last two are heavy only on top of each other.
const PIECES: Array[StringName] = [&"golden_monitor", &"car_battery", &"golden_register"]
## From the door, whose outside is its -Z and the south of the island.
const PLATES: Array[Vector3] = [Vector3(-0.95, 0.15, -1.95), Vector3(0.95, 0.15, -1.95),
		Vector3(0.0, 0.15, 1.95)]
const UP_TO_THE_DOOR: Vector3 = Vector3(0.0, 0.05, -2.0)
const UNDER_THE_LEAF: Vector3 = Vector3(0.0, 0.05, 0.0)
const JUST_INSIDE: Vector3 = Vector3(0.0, 0.05, 0.9)
## From the seesaw, which throws to the north.
const LOW_END: Vector3 = Vector3(0.0, 0.3, 1.3)
const LOW_EDGE: Vector3 = Vector3(0.0, 0.7, 1.7)
const HIGH_END: Vector3 = Vector3(0.0, 1.7, -1.4)
const BEFORE_IT: Vector3 = Vector3(0.0, 0.05, 3.2)
## In the open south of the parking lot, each player's own.
const ASIDE: Array[Vector3] = [Vector3(4.0, 0.05, 7.0), Vector3(1.0, 0.05, 7.0)]
const SAME_PLACE_M: float = 0.02
## How long the door stays open, and how much later at most a guest sees it move.
const OPEN_S: float = 4.0
const EARLY_S: float = 0.1
const LATE_S: float = 0.5
## Two in a second. A guest may hear the shutter instead of the last one.
const TICKS: int = 7
## From the altar, for whoever got up there: the book copies from 2.6 m.
const BY_THE_ALTAR_M: float = 2.0

var _shown: PuzzlesProbe


func _new_probe() -> WinchProbe:
	_shown = PuzzlesProbe.new()
	return _shown


func _play() -> void:
	_net.world_seed = ROOM
	await _enter_with(1)
	await _who_enters_later_finds_them_as_they_are()
	await _the_next_night_they_are_somewhere_else()
	await _one_alone_does_not_open_it()
	await _two_weights_open_it()
	await _it_shuts_on_the_hosts_time()
	await _it_waits_for_who_is_under_it()
	await _one_alone_gets_out()
	await _the_seesaw_throws_a_friend_to_the_altar()
	await _who_flew_copies_the_spell_there()
	await _a_slow_computer_flies_as_far()
	_equal(_probe.shown_by(GUEST, "book_solid_in_flight"), false, "the book never supports the guest in either flight")
	await _close_room()
	_finish("PUZZLES")


func _who_enters_later_finds_them_as_they_are() -> void:
	_lay_out(PIECES)
	for plate: int in 2:
		_arena.place(_probe.crate(plate), _by_the_door(PLATES[plate] + Vector3.UP * 0.5),
				GreyboxArena.Move.LAID_OUT)
	_lay(MONITOR, _by_the_seesaw(HIGH_END))
	await _all_show("leaf", "open", "a crate on each plate opens the door")
	await _enter_with(2)
	await _all_show("plates", [0, 1], "who enters later finds the same plates down")
	await _all_show("leaf", "open", "the door open")
	await _all_show("lamp", "open", "and its lamp saying so")
	await _all_show("seesaw", "high end down", "and the seesaw tipped")
	await _are_in_their_places("the first night")


func _the_next_night_they_are_somewhere_else() -> void:
	var before: Array[Vector3] = _places()
	_game.start_night(1, 2)
	await _until(func() -> bool: return _places() != before)
	_equal(_places().filter(before.has), [], "the next night has another place for each")
	await _are_in_their_places("it")
	await _all_show("leaf", "shut", "with nothing on the plates the door shuts")
	await _all_show("seesaw", "low end down", "and the seesaw goes back")


func _are_in_their_places(night: String) -> void:
	await _until(func() -> bool: return _off_places_m() < SAME_PLACE_M)
	_equal(_off_places_m() < SAME_PLACE_M, true,
			"%s has the door, the seesaw and the altar in their places in every game" % night)


func _off_places_m() -> float:
	var there: Array[Vector3] = _places()
	return _probe.all_show("puzzles_at").map(func(shown: Array) -> float:
		return range(3).map(func(piece: int) -> float: return shown[piece].distance_to(there[piece])).max()).max()


## Where the rooms of tonight's market leave them room.
func _places() -> Array[Vector3]:
	var there: Array[Vector3] = []
	for group: StringName in [&"plate_door_spots", &"seesaw_spots", &"high_altar_spots"]:
		there.append((get_first_node_in_group(group) as Node3D).global_position)
	return there


func _one_alone_does_not_open_it() -> void:
	_lay_out(PIECES)
	_put_away_the_pieces()
	_put(HOST, _lot(ASIDE[HOST]))
	_put(GUEST, _by_the_door(PLATES[0]))
	await _all_show("plates", [0], "a wizard holds one plate down")
	_lay(BATTERY, _by_the_door(PLATES[1] + Vector3.UP * 0.3))
	await _until(func() -> bool: return _loot[BATTERY].linear_velocity.length() < 0.1)
	await _wait(0.5)
	_equal([_probe.all_show("plates"), _probe.all_show("leaf")], [_in_each_game([0]), _in_each_game("shut")],
			"and something light is not enough for the other")
	_put(GUEST, _by_the_door(UP_TO_THE_DOOR))
	await _all_show("plates", [], "between them they hold none")
	_press(GUEST, KEY_W, true)
	await _wait(1.5)
	_press(GUEST, KEY_W, false)
	_equal(_off_the_door_m() < 0.0, true, "and the door lets nobody by (%.1f m)" % _off_the_door_m())


func _two_weights_open_it() -> void:
	_put(GUEST, _by_the_door(PLATES[0]))
	_lay(REGISTER, _by_the_door(PLATES[1] + Vector3.UP * 0.9))
	await _all_show("plates", [0, 1], "a second piece on top of it is")
	await _all_show("leaf", "open", "which opens the door in every game")
	_put_away_the_pieces()
	await _all_show("plates", [0], "without them")
	await _all_show("leaf", "shut", "it shuts again")
	_put(HOST, _by_the_door(PLATES[1]))
	await _all_show("leaf", "open", "and two wizards open it with nothing else")


## The two of them are on the plates, and then only the host.
func _it_shuts_on_the_hosts_time() -> void:
	var before: Array = _ticks_heard()
	_put(GUEST, _lot(ASIDE[GUEST]))
	await _until(func() -> bool: return _probe.shown_by(HOST, "lamp") == "closing")
	var open_s: Array[float] = [0.0, 0.0]
	var is_open: Array = [true, true]
	while true in is_open and open_s.max() < WAIT_SEC:
		is_open = _probe.all_show("leaf").map(func(leaf: String) -> bool: return leaf == "open")
		for viewer: int in 2:
			open_s[viewer] += float(is_open[viewer]) / Engine.physics_ticks_per_second
		await physics_frame
	_equal([open_s.min() > OPEN_S - EARLY_S, open_s.max() < OPEN_S + LATE_S], [true, true],
			"let go of, it stays open for 4 s in every game (%.2f and %.2f)" % open_s)
	await _all_show("leaf", "shut", "and then it shuts")
	await _all_show("lamp", "shut", "with its lamp")
	_equal(range(2).filter(func(viewer: int) -> bool: return _ticks_heard()[viewer] - before[viewer] < TICKS),
			[], "and every game heard the time run out")


func _ticks_heard() -> Array:
	return _probe.all_show("heard").map(func(heard: Dictionary) -> int: return heard.get(&"door_tick", 0))


func _it_waits_for_who_is_under_it() -> void:
	_put(GUEST, _by_the_door(PLATES[0]))
	await _all_show("leaf", "open", "open once more")
	_put(GUEST, _by_the_door(UNDER_THE_LEAF))
	await _all_show("lamp", "shut", "with the time over")
	await _wait(1.0)
	_equal([_probe.all_show("leaf"), _probe.count(GUEST, "tumbled", true)], [_in_each_game("open"), 0],
			"it stays up over whoever is under it")
	_put(HOST, _lot(ASIDE[HOST]))
	_put(GUEST, _by_the_door(JUST_INSIDE))
	await _all_show("leaf", "shut", "and comes down behind them")


func _one_alone_gets_out() -> void:
	await _walk_to(GUEST, _by_the_door(PLATES[2]), 0.3, 1.0)
	await _all_show("plates", [2], "whoever stays inside alone steps on the plate there")
	await _all_show("leaf", "open", "and opens the door")
	_press(GUEST, KEY_S, true)
	await _until(func() -> bool: return _off_the_door_m() < -1.0)
	_press(GUEST, KEY_S, false)
	_equal(_off_the_door_m() < -1.0, true, "in time to walk out (%.1f m)" % _off_the_door_m())


## The guest walks onto the low end with the book, and the host drops onto the other.
func _the_seesaw_throws_a_friend_to_the_altar() -> void:
	await _take_from(GUEST, _pedestal() + Vector3(0.0, 0.1, 2.5))
	await _held_by(GUEST, "the guest has the book")
	_put(GUEST, _by_the_seesaw(BEFORE_IT))
	await _until(func() -> bool: return _probe.own_place(GUEST).distance_to(_by_the_seesaw(BEFORE_IT)) < 0.3)
	await _walk_to(GUEST, _by_the_seesaw(LOW_END), 0.3, 1.0)
	await _wait(0.5)
	_equal(_probe.all_show("seesaw"), _in_each_game("low end down"), "on the low end alone nothing happens")
	await _flies_to_the_altar("the guest")
	_equal(_probe.count(GUEST, "hat", false), 2, "without the hat")
	_put(HOST, _by_the_seesaw(BEFORE_IT))
	await _all_show("seesaw", "low end down", "and the seesaw is ready for the next one")


func _who_flew_copies_the_spell_there() -> void:
	# E takes whatever is closest, and the hat flew along.
	_shown.put_aside_hats_and_beards.rpc_id(_net.peer_at(GUEST), AWAY)
	await _walk_to(GUEST, _book(), 0.8, 1.2)
	await _tap(GUEST, KEY_E)
	await _held_by(GUEST, "the book flew along")
	await _all_show("high_altar", DARK, "the high altar teaches its spell to whoever got there")
	await _all_show("page", "Ímã Caótico\n1 carga · 70 moedas", "which is in the book")


## The guest, on the edge of the low end and still with the book.
func _a_slow_computer_flies_as_far() -> void:
	_shown.slow_down.rpc_id(_net.peer_at(GUEST))
	_put(GUEST, _by_the_seesaw(LOW_EDGE))
	await _until(func() -> bool: return _probe.own_place(GUEST).distance_to(_by_the_seesaw(LOW_EDGE)) < 0.6)
	await _wait(0.5)
	await _flies_to_the_altar("whoever has a slow computer")


func _flies_to_the_altar(who: String) -> void:
	_put(HOST, _by_the_seesaw(HIGH_END))
	await _until(func() -> bool: return _probe.count(GUEST, "tumbled", true) == 2)
	_equal(_probe.count(GUEST, "tumbled", true), 2, "a friend on the high end throws %s" % who)
	await _until(func() -> bool: return _probe.count(GUEST, "tumbled", false) == 2)
	var altar: Vector3 = _shown.high_altar().global_position
	var off_m: Array = range(2).map(func(viewer: int) -> float:
		return _probe.shown(viewer, GUEST)["at"].distance_to(altar))
	_equal(off_m.max() < BY_THE_ALTAR_M, true, "up to the high altar (%.1f and %.1f m from it)" % off_m)
	_equal([_probe.count(GUEST, "tumbled", false), _probe.shown_by(GUEST, "falls")], [2, _falls(GUEST, RescueSync.Fall.NONE)],
			"where they get up again, unhurt")


func _put_away_the_pieces() -> void:
	for piece: int in PIECES.size():
		_lay(piece, AWAY + Vector3(piece * 1.5, 0.0, 0.0))


func _by_the_door(there: Vector3) -> Vector3:
	return _shown.plate_door().global_transform * there


func _by_the_seesaw(there: Vector3) -> Vector3:
	return _shown.seesaw().global_transform * there


## How far in from the door the guest is, by their own game.
func _off_the_door_m() -> float:
	return _shown.plate_door().to_local(_probe.own_place(GUEST)).z
