extends EnemyGamesCheck # seconds: 31 # green: ^ROUTE EFFECTS SUMMARY: [1-9][0-9]* passed, 0 failed
## Two players and then a third on three routes: each modifier changes the night in every game
## alike, from the moment they leave, and the next night is one like any other.
## Intent: the table of docs/GDD.md 4.2 (what each modifier does), docs/PROGRESS.md M3.4a and
## docs/CONTRACTS.md 7.11 for the numbers and for the lanterns that the Guild lends.
## Run: godot --headless --path . --script res://tests/route_effects_check.gd

const GUEST: int = CASTER
## The cold room is offered from the second cycle on.
const CYCLE: int = 2
const PIECES: Array[StringName] = [&"expired_can", &"car_battery", &"bottle_crate", &"golden_register"]
const WHOLE: Array = [15, 35, 45, 260]
## Half as much again for the fragile loot and half again for risk 3, in whole coins.
const DEARER: Array = [34, 79, 101, 585]
const CRATE: int = 2
const REGISTER: int = 3
## In the open south of the yard at home, and how high over it the crate is let go.
const YARD: Vector3 = Vector3(6.0, 0.25, 14.0)
const DROP_M: float = 1.4
## Of the integrity, for two falls that are never quite the same.
const NEAR: float = 0.04
const KINDS: Array[EnemySync.Kind] = [EnemySync.Kind.PIGEON, EnemySync.Kind.INSPECTOR,
		EnemySync.Kind.MANNEQUIN]
const LAMP_POSTS: int = 2

var _loot: LootSync
var _desk: SaleCounter


func _has_night_enemies() -> bool:
	return true


func _has_route_effects() -> bool:
	return true


func _new_probe() -> WinchProbe:
	_shown = RouteProbe.new()
	return _shown


func _play() -> void:
	await _enter_with(2)
	_loot = current_scene.get_node(^"LootSync") as LootSync
	_desk = current_scene.get_node(^"HubIsland/Office/SaleCounter") as SaleCounter
	await _fragile_loot_in_a_blackout()
	await _who_enters_later_is_in_the_dark_too()
	await _the_sale_pays_it_and_the_next_night_is_like_any_other()
	await _flocks_and_an_open_cold_room()
	await _a_reinforced_inspector()
	await _close_room()
	_finish("ROUTE EFFECTS")


func _fragile_loot_in_a_blackout() -> void:
	_game.start_night(CYCLE, 1)
	_lay_out(PIECES)
	_pick([&"fragile_loot", &"blackout"])
	await _all_show("loot", WHOLE, "before they leave, each piece is worth what it always is")
	_equal(_probe.all_show("lamps").min() > 0, true, "and the island has its lamps on")
	await _all_show("lanterns", [], "and nobody has a lantern")
	var usual: float = await _lost_in_a_fall()
	_game.depart()
	await _all_show("loot", DEARER.map(func(coins: int) -> int:
		return coins if coins != DEARER[CRATE] else roundi(coins * (1.0 - usual))),
			"on the way, the fragile loot is worth half as much again")
	var fragile: float = await _lost_in_a_fall()
	_equal([usual > 0.0, absf(fragile - 2.0 * usual) < NEAR], [true, true],
			"and the same fall costs it twice as much (%.2f and %.2f)" % [usual, fragile])
	await _all_show("lamps", 0, "the lamps of the island are out")
	await _all_show("posts", LAMP_POSTS, "except for the lanterns of the parking lot")
	await _all_show("lanterns", [HOST, GUEST], "and each of the two has a lantern of the Guild")
	await _all_show("sun", true, "at home the sun is still up")
	await _moor_at_the_island()
	for slot: int in [HOST, GUEST]:
		_put(slot, _lot(Vector3(2.0 + slot * 2.0, 0.05, 2.0)))
	await _all_show("sun", false, "and over the island it is not")


func _who_enters_later_is_in_the_dark_too() -> void:
	var worth: Array = _probe.shown_by(HOST, "loot")
	await _enter_with(3)
	_put(LATE, _lot(Vector3(0.0, 0.05, 4.0)))
	await _all_show("lanterns", [HOST, GUEST, LATE], "who enters in the middle of it gets a lantern too")
	await _all_show("lamps", 0, "and finds the lamps out")
	await _all_show("sun", false, "and no sun")
	await _all_show("loot", worth, "and the loot at the price of the route")


func _the_sale_pays_it_and_the_next_night_is_like_any_other() -> void:
	_arena.place(_loot.loot[CRATE], _lot(Vector3(6.0, 0.5, 6.0)),
			BodySnapshot.Move.LAID_OUT)  # what is left there is not sold
	var pad: Vector3 = (current_scene.get_node(^"HubIsland") as Haven).points.global_position
	_arena.place(_probe.broom(), pad + Vector3(0.0, 0.7, -2.7), BodySnapshot.Move.LAID_OUT)
	_probe.broom().engage_anchor()
	await _until(func() -> bool: return _game.phase == GameManagerNode.SETTLEMENT)
	for slot: int in [HOST, LATE]:
		_put(slot, YARD + Vector3(slot, 0.0, 0.0))
	await _put_at(GUEST, _desk.sale_point)
	_arena.place(_loot.loot[REGISTER], _desk.sale_point.global_position + Vector3(1.0, -0.8, -1.5),
			BodySnapshot.Move.LAID_OUT)
	await _shows(GUEST, "prompt", "[E] Fechar a venda e a noite · %d moedas" % DEARER[REGISTER])
	await _press_twice(GUEST)
	await _until(func() -> bool: return _game.phase == GameManagerNode.PREPARATION)
	_equal(_economy.balance, DEARER[REGISTER], "the Guild pays the price of the route")
	await _all_show("lanterns", [], "then it takes its lanterns back")
	_equal(_probe.all_show("lamps").min() > 0, true, "and the lamps are on again")
	await _all_show("loot", _pieces().map(func(item: LootItem) -> int:
		return item.data.base_value), "and the new loot costs what it always does")


func _flocks_and_an_open_cold_room() -> void:
	_game.start_night(CYCLE, 1)
	_pick([&"pigeon_flocks", &"open_cold_room"])
	await _are_out_there([2, 1, 1], "a night like any other has two pigeons, an inspector and a mannequin")
	_equal(_leave_a_cold_place_for_the_door(), true,
			"on this one the best piece left a place in the cold room to wait behind the door")
	var before: int = _pieces().size()
	var in_the_cold: int = _pieces().filter(func(item: LootItem) -> bool:
		return _is_in_the_cold(item.global_position)).size()
	_game.depart()
	await _are_out_there([5, 1, 3], "flocks are five pigeons, and the open cold room wakes three mannequins")
	var nests: Array = _probe.shown_by(HOST, "nests")
	_equal(_apart(nests), 5, "each pigeon has a nest of its own")
	await _all_show("nests", nests, "in the same places in every game")
	# On a guest a piece shows before it has slid to its place.
	var added: Callable = func() -> Array:
		return _probe.all_show("loot_at").map(func(places: Array) -> Array:
			return [places.size() - before, places.filter(_is_in_the_cold).size() - in_the_cold])
	var expected: Array = _in_each_game([3, mini(3, _cold_spots().size() - in_the_cold)])
	await _until(func() -> bool: return added.call() == expected)
	_equal(added.call(), expected, "there are three more pieces of loot, in the cold room while it has a place")


## The best piece was drawn for the cold room and waits behind the door of the generator instead.
## Its place there is free, and the other piece that is in there makes the route need it.
func _leave_a_cold_place_for_the_door() -> bool:
	var plain: Array[StringName] = []
	plain.resize(NightPool.MOST)
	plain.fill(&"expired_can")
	plain[0] = &"golden_register"
	var with_generator: Array[StringName] = plain.duplicate()
	with_generator[1] = &"portable_generator"
	for draw: int in 1000:
		_lay_out(plain, draw)
		if _is_in_the_cold(_loot.loot[0].global_position):
			_lay_out(with_generator, draw)
			if _pieces().any(func(item: LootItem) -> bool: return _is_in_the_cold(item.global_position)):
				return true
	return false


func _a_reinforced_inspector() -> void:
	_game.start_night(CYCLE, 1)
	_pick([&"extra_inspectors"])
	await _are_out_there([2, 1, 1], "the flocks are gone by the next night")
	_equal(_probe.shown_by(HOST, "nests").size(), 2, "with their nests")
	_game.depart()
	await _are_out_there([2, 3, 1], "a reinforced inspector is three of them")


func _pick(ids: Array[StringName]) -> void:
	NightRoutes.pick(current_scene.get_node(^"RouteChoice") as RouteChoice, CYCLE, ids)


## The same draw puts the same pieces in the same places.
func _lay_out(ids: Array[StringName], draw: int = 0) -> void:
	var night: Array[ItemData] = []
	night.assign(ids.map(func(id: StringName) -> ItemData: return load("res://data/items/%s.tres" % id)))
	_loot._dice.seed = draw
	_loot.lay_out(night)


## The ones that this night has.
func _pieces() -> Array[LootItem]:
	return _loot.loot.filter(func(item: LootItem) -> bool: return item.data != null)


## Of the integrity of the crate, let go over the yard.
func _lost_in_a_fall() -> float:
	var crate: LootItem = _loot.loot[CRATE]
	var before: float = ItemWorth.integrity_of(crate)
	_arena.place(crate, YARD + Vector3.UP * DROP_M, BodySnapshot.Move.LAID_OUT)
	await _until(func() -> bool: return ItemWorth.integrity_of(crate) < before)
	await _wait(1.0)
	return before - ItemWorth.integrity_of(crate)


## Pigeons, inspectors and mannequins, no two of a kind in the same place.
func _are_out_there(counts: Array, text: String) -> void:
	var seen: Callable = func() -> Array:
		return _probe.all_show("enemies").map(func(enemies: Dictionary) -> Array:
			return KINDS.map(func(kind: EnemySync.Kind) -> int:
				return _apart(enemies.values().filter(func(enemy: Dictionary) -> bool:
					return enemy["kind"] == kind).map(func(enemy: Dictionary) -> Vector3: return enemy["at"]))))
	await _until(func() -> bool: return seen.call() == _in_each_game(counts))
	_equal(seen.call(), _in_each_game(counts), text)


## How many places these are, a metre or more from one another.
static func _apart(places: Array) -> int:
	var found: Array[Vector3] = []
	for place: Vector3 in places:
		if found.all(func(other: Vector3) -> bool: return other.distance_to(place) > 1.0):
			found.append(place)
	return found.size()


func _cold_spots() -> Array[Node]:
	return get_first_node_in_group(LootSync.COLD_ROOMS).find_children("*", "Marker3D", true, false).filter(
			func(spot: Node) -> bool: return spot.is_in_group(LootSync.SPOTS))


func _is_in_the_cold(place: Vector3) -> bool:
	return _cold_spots().any(func(spot: Node3D) -> bool: return spot.global_position.distance_to(place) < 0.5)
