class_name IslandBuilderTests
extends RefCounted
## What the island of a night must be, whatever its number, read from where the scenes
## stand and never from the plan of the layout. Called by tests/run_tests.gd.
## Intent: docs/PROGRESS.md M3.1 (100 seeds without a disconnected island, the same island
## from the same seed, a seed that fails moves on by itself), M3.3 (neighbouring seeds do not
## repeat a layout) and docs/GDD.md 4.2 (all ten modules, a vault at an end, a search from
## the landing).

const LOT: PackedScene = preload("res://scenes/world/modules/module_01_parking_lot.tscn")
const DATA: RouteData = preload("res://data/routes/parking_lot.tres")
const SEEDS: int = 100
const CELL_M: float = 16.0
const NEAR_M: float = 0.01
const OFFICE: StringName = &"Module09ManagerOffice"

var _net: NetworkManagerNode
var _game: GameManagerNode
## Gets (actual, expected, label).
var _equal: Callable


func run(tree: SceneTree, equal: Callable) -> void:
	_net = tree.root.get_node(^"NetworkManager") as NetworkManagerNode
	_game = tree.root.get_node(^"GameManager") as GameManagerNode
	_equal = equal
	var nights: int = _game.nights
	_game.nights = 1
	var route: Route = _new_route(tree)
	var found: Dictionary[String, Array] = {"cut off": [], "overlap": [], "office": [], "outside": []}
	var places: Dictionary[int, Array] = {}
	var lot_ends_z: float = _back_of_the_lot(route)
	for world_seed: int in range(1, SEEDS + 1):
		places[world_seed] = _places_with(route, world_seed)
		var links: Dictionary[Node, Array] = _links(route.island_builder.built_modules)
		if _walk(links, route.island_builder.built_modules[0]).size() != 9:
			found["cut off"].append(world_seed)
		if links[route.island_builder.get_node(NodePath(OFFICE))].size() != 1:
			found["office"].append(world_seed)
		if _overlaps(places[world_seed], lot_ends_z):
			found["overlap"].append(world_seed)
		if not _is_inside(route.island, places[world_seed]):
			found["outside"].append(world_seed)
	_equal.call(range(1, SEEDS).filter(func(world_seed: int) -> bool:
		return places[world_seed] == places[world_seed + 1]), [], "Neighbouring seeds never have the same island")
	_equal.call(found["cut off"], [], "%d seeds: every module is reached from the entrance, door to door" % SEEDS)
	_equal.call(found["overlap"], [], "No module in the place of another one, nor of the parking lot")
	_equal.call(found["office"], [], "The vault of the office is at an end of the island")
	_equal.call(found["outside"], [], "And whoever stands in any of them is on the island")
	_test_another_computer(tree, places)
	_test_a_number_that_fails()
	_test_another_night(route)
	await _test_on_foot(tree, route)
	route.free()
	_net.world_seed = 0
	_game.nights = nights


## It has built none of the islands that came before, and builds them the other way round.
func _test_another_computer(tree: SceneTree, places: Dictionary[int, Array]) -> void:
	var route: Route = _new_route(tree)
	var other: Array[int] = []
	for world_seed: int in range(SEEDS, 0, -1):
		if _places_with(route, world_seed) != places[world_seed]:
			other.append(world_seed)
	_equal.call(other, [], "The same seed is the same island, whatever was built before")
	route.free()


func _test_a_number_that_fails() -> void:
	var failed: int = 0
	var wrong: Array[int] = []
	for world_seed: int in SEEDS:
		var number: int = IslandLayout.seed_of_night(world_seed, 1)
		var result: Dictionary = IslandLayout.compute_layout(number)
		var used: int = result["used_seed"]
		if used == number:
			continue
		failed += 1
		if used < number or result["fallback"] or IslandLayout.compute_layout(used)["layout"] != result["layout"]:
			wrong.append(world_seed)
	_equal.call([failed > 0, wrong], [true, []],
			"A number without room for every module gives way to the next one (%d did)" % failed)


## A guest may hear of the night when it is already home, in the phase it was in.
func _test_another_night(route: Route) -> void:
	var economy: EconomyManagerNode = _game.get_node(^"/root/EconomyManager")
	var islands: Dictionary[Array, bool] = {}
	for night: int in range(2, 12):
		_game.share_night(_game.cycle, _game.night, night, _game.phase, economy.balance, economy.quota,
				economy.broom_id)
		islands[_places(route)] = true
	_equal.call(islands.size(), 10, "Each of ten nights of a room has an island of its own")


func _test_on_foot(tree: SceneTree, route: Route) -> void:
	await tree.physics_frame
	await tree.physics_frame
	var landing: Vector3 = (route.island.get_node(^"SpawnPoints/SpawnPointP1") as Node3D).global_position
	landing.y = route.island.global_position.y
	var floor_there: Array[Vector3] = IslandModuleTests.walked_from(route.island, landing)
	var unseen: Array = route.island_builder.built_modules.filter(func(module: Node3D) -> bool:
		return not floor_there.any(func(here: Vector3) -> bool:
			return here.distance_to(module.global_position) < CELL_M * 0.4)
	).map(func(module: Node3D) -> StringName: return module.name)
	_equal.call(unseen, [], "A wizard walks from the landing into every module, over the walkway")


func _new_route(tree: SceneTree) -> Route:
	var route: Route = Route.new()
	route.data = DATA
	var island: Haven = LOT.instantiate() as Haven
	island.name = &"Island"
	route.add_child(island)
	tree.root.add_child(route)
	return route


func _places_with(route: Route, world_seed: int) -> Array:
	_net.world_seed = world_seed
	_game.phase_changed.emit(_game.phase)
	return _places(route)


func _places(route: Route) -> Array:
	return route.island_builder.built_modules.map(func(module: Node3D) -> Transform3D:
		return module.global_transform)


## The modules with a connector at the same place as one of its own.
func _links(modules: Array[Node3D]) -> Dictionary[Node, Array]:
	var links: Dictionary[Node, Array] = {}
	var ways: Array[Array] = []
	for module: Node3D in modules:
		links[module] = []
		for marker: Node in module.find_children("Connector*", "Marker3D", true, false):
			ways.append([module, (marker as Node3D).global_position])
	for one: Array in ways:
		for other: Array in ways:
			if one[0] != other[0] and (one[1] as Vector3).distance_to(other[1]) < NEAR_M:
				links[one[0]].append(other[0])
	return links


func _walk(links: Dictionary[Node, Array], from: Node) -> Array[Node]:
	var reached: Array[Node] = [from]
	for module: Node in reached:
		for next: Node in links[module]:
			if not next in reached:
				reached.append(next)
	return reached


## The walkway to the market is part of it.
func _back_of_the_lot(route: Route) -> float:
	var back_z: float = INF
	for part: Node in [route.island, route.island_builder.get_node(^"Walkway")]:
		for node: Node in part.find_children("*", "CollisionShape3D", true, false):
			var solid: CollisionShape3D = node as CollisionShape3D
			var fills: AABB = solid.global_transform * solid.shape.get_debug_mesh().get_aabb()
			back_z = minf(back_z, fills.position.z)
	return back_z


func _overlaps(places: Array, lot_ends_z: float) -> bool:
	for one: int in places.size():
		var at: Vector3 = (places[one] as Transform3D).origin
		if at.z + CELL_M * 0.5 > lot_ends_z + NEAR_M:
			return true
		for other: int in one:
			if at.distance_to((places[other] as Transform3D).origin) < CELL_M - NEAR_M:
				return true
	return false


func _is_inside(island: Haven, places: Array) -> bool:
	var half: float = CELL_M * 0.5
	return places.all(func(place: Transform3D) -> bool:
		return island.holds(place * Vector3(-half, 0.0, -half)) and island.holds(place * Vector3(half, 0.0, half)))
