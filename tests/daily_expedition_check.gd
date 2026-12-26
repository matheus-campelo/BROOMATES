extends "res://tests/hub_terminals_check.gd"
## Two groups that never met pick the Daily Expedition on the same day: the same island, loot,
## enemies and route for both, for one night, which then counts like any other.
## Intent: docs/PROGRESS.md M3.11 ("Expedição Diária da A.R.C.A. com seed global por data UTC
## no Mapa Estelar") and docs/GDD.md 3.6; docs/CONTRACTS.md 7.11 for the day, the host's.
## Run: godot --headless --path . --script res://tests/daily_expedition_check.gd

const DAILY: int = 3
## 2026-12-24, 25 and 26 since 1970-01-01, counted by hand.
const EVE: int = 20811
const DATES: Array = ["24/12", "25/12", "26/12"]


func _has_night_enemies() -> bool:
	return true


func _play() -> void:
	await _enter_with(2)
	_economy.sell_book([PUSH], 0)
	_economy.equip_page(PUSH.id)
	var own: Array = (await _the_island())[0]
	var kept: Array = _what_the_night_keeps()
	await _put_at(BUYER, _hub.star_map().point)
	for tap: int in DAILY:
		await _tap(BUYER, KEY_E)
	await _all_lit(DAILY, "a guest picks the Daily Expedition for everybody, after the group's own routes")
	_equal(_hub.all_show("news"), _in_each_game(RadioFenda.DAILY), "the radio of every game talks of it")
	_equal(absi(_game.daily * 86400 - int(Time.get_unix_time_from_system())) < 86400, true, "of today's date")
	await _tap(BUYER, KEY_E)
	await _all_lit(0, "and after it comes the first route again")
	_equal((await _the_island())[0], own, "with the group's own island")
	_equal(_what_the_night_keeps(), kept, "looking around takes neither the night, the pages nor the routes")
	var days: Array = await _three_days()
	_equal([days[0][0] != days[1][0], days[1][0] != days[2][0],
			days.any(func(day: Array) -> bool: return day[0] == own)], [true, true, false],
			"each day has an island of its own, and none is the group's")
	await _enter_with(3)
	_equal(await _the_island(), days[2], "who enters later finds the Daily Expedition too")
	_game.depart()
	_equal((current_scene.get_node(^"RouteChoice") as RouteChoice).flown,
			RouteChoice.daily_route(EVE + 2), "its route is what they fly")
	_game.start_night(1, 2)
	_equal([_game.daily, (await _the_island())[0] == days[2][0]], [0, false], "for one night only")
	await _close_room()
	_net.create_room()
	await _enter_with(2)
	_equal(await _three_days(), days, "another group, in another room, has the same three days")
	await _close_room()
	_finish("DAILY EXPEDITION")


## Of the host, whose clock is the one that counts.
func _three_days() -> Array:
	var days: Array = []
	for index: int in DATES.size():
		_game.visit(EVE + index)
		(current_scene.get_node(^"RouteChoice") as RouteChoice)._tell(0, DAILY)
		await _until(func() -> bool: return _hub.all_show("map_title").all(_says.bind(DATES[index])))
		_equal(_hub.all_show("map_title").all(_says.bind(DATES[index])), true,
				"every game reads that it is the one of %s" % DATES[index])
		days.append(await _the_island())
	return days


func _says(title: String, date: String) -> bool:
	return title.begins_with("DIÁRIA DE " + date)


func _all_lit(star: int, text: String) -> void:
	await _until(func() -> bool: return _hub.all_show("routes").all(func(map: Array) -> bool: return map[1] == star))
	_equal(_hub.all_show("routes").map(func(map: Array) -> Array: return map.slice(0, 2)),
			_in_each_game([RISKS, star]), text)


## Where the rooms are, in every game, and where the host has the loot and the enemies.
func _the_island() -> Array:
	await _until(func() -> bool: return _probe.each_shows("market", _hub.market()))
	_equal(_probe.each_shows("market", _hub.market()), true, "the rooms are in the same places in every game")
	var market: IslandBuilder = (current_scene.get_node(^"Route") as Route).island_builder
	return [_hub.market(), (current_scene.get_node(^"LootSync") as LootSync).loot.map(func(piece: LootItem) -> Array:
			return [piece.data.id, _nearest(piece, market)] if piece.data != null else []),
		(current_scene.get_node(^"EnemySync") as EnemySync).get_children().filter(
			func(node: Node) -> bool: return node is BaseEnemy).map(
			func(enemy: BaseEnemy) -> Vector3: return enemy.post)]


func _nearest(piece: Node3D, market: IslandBuilder) -> NodePath:
	var spots: Array[Node] = get_nodes_in_group(LootSync.SPOTS)
	spots.sort_custom(func(one: Node3D, other: Node3D) -> bool:
		return (one.global_position.distance_squared_to(piece.global_position)
				< other.global_position.distance_squared_to(piece.global_position)))
	return market.get_path_to(spots[0])


func _what_the_night_keeps() -> Array:
	return [_game.phase, _game.cycle, _game.night, _game.nights, _economy.pages, _economy.equipped,
			_hub.all_show("routes")[0]]
