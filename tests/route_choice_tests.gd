class_name RouteChoiceTests
extends RefCounted
## What the Star Map offers over many nights. Called by tests/run_tests.gd.
## Intent: docs/GDD.md 4.2 "3 rotas com risco/recompensa legíveis" over its table of six
## modifiers, and docs/PROGRESS.md M2.10 "mesma escolha em todos", where every computer
## works the routes out of the same number.

const NIGHTS: int = 300
## The cold room waits for the second cycle (docs/CONTRACTS.md 4), and the gale for the wind it
## promises (7.11).
const FIRST_CYCLE: Array = [&"blackout", &"extra_inspectors", &"fragile_loot", &"pigeon_flocks"]
const LATER: Array = [&"blackout", &"extra_inspectors", &"fragile_loot", &"open_cold_room",
		&"pigeon_flocks"]


static func run(equal: Callable) -> void:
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
