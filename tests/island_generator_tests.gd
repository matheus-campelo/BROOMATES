class_name IslandGeneratorTests
extends RefCounted
## What the island of a night must be, whatever its number, read from where the scenes
## stand and never from the plan of the generator. Called by tests/run_tests.gd.
## Intent: docs/PROGRESS.md M3.1 (100 seeds without a disconnected island, the same island
## from the same seed, a seed that fails moves on by itself) and docs/GDD.md 4.2 (all ten
## modules, a vault at an end, a search from the landing).

const LOT: PackedScene = preload("res://scenes/world/modules/module_01_parking_lot.tscn")
const SEEDS: int = 100
const NEAR_M: float = 0.01
const OFFICE: StringName = &"Module09ManagerOffice"

var _net: NetworkManagerNode
var _game: GameManagerNode


## The arguments of equal are (actual, expected, label).
func run(tree: SceneTree, equal: Callable) -> void:
	_net = tree.root.get_node(^"NetworkManager") as NetworkManagerNode
	_game = tree.root.get_node(^"GameManager") as GameManagerNode
	var island: Haven = _new_island(tree)
	var found: Dictionary[String, Array] = {"cut off": [], "overlap": [], "office": [], "outside": []}
	var places: Dictionary[int, Array] = {}
	var lot_ends_z: float = _back_of_the_lot(island)
	for world_seed: int in range(1, SEEDS + 1):
		places[world_seed] = _places_with(island, world_seed)
		var links: Dictionary[Node, Array] = _links(island)
		if _walk(links, island).size() != IslandGenerator.MODULES.size() + 1:
			found["cut off"].append(world_seed)
		if links[island.get_node("Market/" + OFFICE)].size() != 1:
			found["office"].append(world_seed)
		if _overlaps(places[world_seed], lot_ends_z):
			found["overlap"].append(world_seed)
		if not _is_inside(island, places[world_seed]):
			found["outside"].append(world_seed)
	equal.call(found["cut off"], [], "%d seeds: every module is reached from the landing, door to door" % SEEDS)
	equal.call(found["overlap"], [], "No module in the place of another one, nor of the parking lot")
	equal.call(found["office"], [], "The vault of the office is at an end of the island")
	equal.call(found["outside"], [], "And whoever stands in any of them is on the island")
	var different: Dictionary[Array, bool] = {}
	for each: Array in places.values():
		different[each] = true
	equal.call(different.size(), SEEDS, "Each seed has an island of its own")
	_test_another_computer(tree, places, equal)
	_test_a_number_that_fails(equal)
	island.free()
	_net.world_seed = 0


## It has built none of the islands that came before, and builds them the other way round.
func _test_another_computer(tree: SceneTree, places: Dictionary[int, Array], equal: Callable) -> void:
	var island: Haven = _new_island(tree)
	var other: Array[int] = []
	for world_seed: int in range(SEEDS, 0, -1):
		if _places_with(island, world_seed) != places[world_seed]:
			other.append(world_seed)
	equal.call(other, [], "The same seed is the same island, whatever was built before")
	island.free()


func _test_a_number_that_fails(equal: Callable) -> void:
	var doors: Array[Array] = [[Vector2i.UP]]
	for scene: PackedScene in IslandGenerator.MODULES:
		var module: Node = scene.instantiate()
		doors.append(IslandGenerator.doors_in(module as Node3D))
		module.free()
	var failed: int = 0
	var wrong: Array[int] = []
	for number: int in SEEDS:
		if not IslandLayout.NOWHERE in IslandLayout.new(number, doors).cells:
			continue
		failed += 1
		var layout: IslandLayout = IslandLayout.of(number, doors)
		if layout.number <= number or IslandLayout.NOWHERE in layout.cells:
			wrong.append(number)
	equal.call([failed > 0, wrong], [true, []],
			"A number without room for every module gives way to the next one (%d did)" % failed)


func _new_island(tree: SceneTree) -> Haven:
	var island: Haven = LOT.instantiate() as Haven
	var market: IslandGenerator = IslandGenerator.new()
	market.name = &"Market"
	island.add_child(market)
	tree.root.add_child(island)
	return island


## Where each module of that seed is, and how it is turned.
func _places_with(island: Haven, world_seed: int) -> Array:
	_net.world_seed = world_seed
	_game.phase_changed.emit(_game.phase)
	return island.get_node(^"Market").get_children().map(func(module: Node) -> Transform3D:
		return (module as Node3D).global_transform)


## The modules with a connector at the same place as one of its own.
func _links(island: Haven) -> Dictionary[Node, Array]:
	var links: Dictionary[Node, Array] = {island: []}
	var ways: Array[Array] = [[island, (island.get_node(^"EntranceConnector") as Node3D).global_position]]
	for module: Node in island.get_node(^"Market").get_children():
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


func _back_of_the_lot(island: Haven) -> float:
	var market: Node = island.get_node(^"Market")
	var back_z: float = INF
	for node: Node in island.find_children("*", "CollisionShape3D", true, false):
		if not market.is_ancestor_of(node):
			var solid: CollisionShape3D = node as CollisionShape3D
			var fills: AABB = solid.global_transform * solid.shape.get_debug_mesh().get_aabb()
			back_z = minf(back_z, fills.position.z)
	return back_z


func _overlaps(places: Array, lot_ends_z: float) -> bool:
	for one: int in places.size():
		var at: Vector3 = (places[one] as Transform3D).origin
		if at.z + IslandGenerator.CELL_M * 0.5 > lot_ends_z + NEAR_M:
			return true
		for other: int in one:
			if at.distance_to((places[other] as Transform3D).origin) < IslandGenerator.CELL_M - NEAR_M:
				return true
	return false


func _is_inside(island: Haven, places: Array) -> bool:
	var half: float = IslandGenerator.CELL_M * 0.5
	return places.all(func(place: Transform3D) -> bool:
		return island.holds(place * Vector3(-half, 0.0, -half)) and island.holds(place * Vector3(half, 0.0, half)))
