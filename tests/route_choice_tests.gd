class_name RouteChoiceTests
extends RefCounted
## What the Star Map offers over many nights. Called by tests/run_tests.gd.
## Intent: docs/PROGRESS.md M3.11 for the Daily Expedition, one for everybody on each UTC date,
## docs/GDD.md 4.2 "3 rotas com risco/recompensa legíveis" over its table of six
## modifiers, and docs/PROGRESS.md M2.10 "mesma escolha em todos", where every computer
## works the routes out of the same number. Issue 80, criterion 1, for what risk pays: each
## point of risk after the first is worth a quarter more, and the map says it.

const NIGHTS: int = 300
const STAR_MAP: PackedScene = preload("res://scenes/world/star_map.tscn")
## 2026-12-25 since 1970-01-01.
const CHRISTMAS: int = 20812
## The cold room and the gale wait for the second cycle (docs/CONTRACTS.md 7.11).
const FIRST_CYCLE: Array = [&"blackout", &"extra_inspectors", &"fragile_loot", &"pigeon_flocks"]
const LATER: Array = [&"blackout", &"extra_inspectors", &"fragile_loot", &"gale",
		&"open_cold_room", &"pigeon_flocks"]


static func run(tree: SceneTree, equal: Callable) -> void:
	for cycle: int in [1, 2]:
		var risks: Dictionary[Array, bool] = {}
		var repeats: int = 0
		var changes: int = 0
		var seen: Dictionary[StringName, bool] = {}
		for draw: int in NIGHTS:
			var routes: Array[Array] = RouteChoice.routes_of(draw, cycle)
			changes += int(routes != RouteChoice.routes_of(draw, cycle))
			risks[routes.map(RouteModifierData.risk_of)] = true
			var offered: Array = routes[0] + routes[1] + routes[2]
			for modifier: RouteModifierData in offered:
				repeats += int(offered.count(modifier) > 1)
				seen[modifier.id] = true
		var ids: Array = seen.keys()
		ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
		equal.call([risks.keys(), repeats, changes], [[[1, 2, 3]], 0, 0],
				"cycle %d: risks 1, 2 and 3 every night, nothing twice, the same for the same number" % cycle)
		equal.call(ids, FIRST_CYCLE if cycle == 1 else LATER, "cycle %d: every modifier of its table comes up" % cycle)
	_each_day_has_a_route_for_everybody(equal)
	_risk_pays(tree, equal)


static func _risk_pays(tree: SceneTree, equal: Callable) -> void:
	equal.call([1, 2, 3].map(EconomyManagerNode.DATA.route_pay), [1.0, 1.25, 1.5],
			"a route pays 25% more for each point of risk after the first")
	var map: StarMap = STAR_MAP.instantiate() as StarMap
	tree.root.add_child(map)
	var routes: Array[Array] = RouteChoice.routes_of(0, 1)
	var shown: Array = []
	for daily: Array in routes:
		var all: Array[Array] = routes.duplicate()
		all.append(daily)
		map.show_routes(all, 0, true, CHRISTMAS)
		shown.append(["Star2", "Star3", "Star4"].map(func(star: String) -> String:
			return (map.get_node(star + "/Risk/Pay") as Label3D).text))
	equal.call(shown, [["PEÇAS +25%", "PEÇAS +50%", ""], ["PEÇAS +25%", "PEÇAS +50%", "PEÇAS +25%"],
			["PEÇAS +25%", "PEÇAS +50%", "PEÇAS +50%"]],
			"and the Star Map says it under each risk, the Daily Expedition's too")
	map.free()


## Also for a group in its first cycle, whatever the cycle of the others.
static func _each_day_has_a_route_for_everybody(equal: Callable) -> void:
	var risks: Array = []
	var ids: Dictionary[StringName, bool] = {}
	var changes: int = 0
	for day: int in range(CHRISTMAS, CHRISTMAS + NIGHTS):
		var route: Array = RouteChoice.daily_route(day)
		changes += int(route != RouteChoice.daily_route(day))
		risks.append(RouteModifierData.risk_of(route))
		for modifier: RouteModifierData in route:
			ids[modifier.id] = true
	var seen: Array = ids.keys()
	seen.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	var week: Array = risks.slice(0, 3)
	week.sort()
	equal.call([changes, week, risks.slice(3) == risks.slice(0, -3)], [0, [1, 2, 3], true],
			"the Daily Expedition: the same route for the same day, and each risk every third day")
	equal.call(seen, FIRST_CYCLE, "and only what a group in its first cycle can meet")
