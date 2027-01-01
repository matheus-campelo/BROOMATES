extends GustGamesCheck # seconds: 135 # green: ^GALE SUMMARY: [1-9][0-9]* passed, 0 failed
## Two players and then a third on the route of the gale: the same clouds as any night blow
## harder on the way, and others blow at the edges of the island, on who flies and on who
## walks, one after the other and never into the abyss.
## Intent: docs/PROGRESS.md M3.4b "as rajadas do M2.11 sopram mais fortes na travessia e também
## nas bordas da ilha, sempre com aviso visual e sonoro antes da força e sem um segundo sistema
## de vento", over the table of docs/GDD.md 4.2, and docs/CONTRACTS.md 7.13 "nunca mata".
## Run: godot --headless --path . --script res://tests/gale_check.gd

const GUEST: int = OPERATOR
const LATE: int = 2
## The gale is offered from the second cycle on.
const CYCLE: int = 2
## The number of a room whose second night has a cloud in the east, by the kiosk, and another
## in the west.
const ROOM: int = 2
const CLOUDS: int = 3
## 1.5 times the force (data/modifiers/gale.tres), less what two flights differ by.
const HARDER: float = 1.3
## In the lot: right behind the kiosk as the east wind blows, and in the open next to it.
const SHELTER: Vector3 = Vector3(12.4, 0.05, 1.6)
const OPEN: Vector3 = Vector3(18.0, 0.05, -2.0)
const LOOT: Vector3 = Vector3(18.0, 0.4, -4.5)
const ARRIVED_M: float = 0.5
## From there nobody walks against it (5.2 m/s), and it blows for 2.5 s.
const CARRIED_M: float = 6.0
const LOOT_MOVED_M: float = 1.0
## How far inland the wind of an edge can take anybody, and half of its width.
const INLAND_M: int = 14
const HALF_WIDTH_M: int = 7

var _most_at_once: int = 0
var _have_blown: Dictionary[Node, bool] = {}


func _has_route_effects() -> bool:
	return true


func _play() -> void:
	_net.world_seed = ROOM
	await _enter_with(2)
	_game.start_night(CYCLE, 1)
	_pick([&"fragile_loot"])
	_tap(PILOT, KEY_E)
	await _all_show("seats", [PILOT, NOBODY], "the pilot in front")
	_tap(OPERATOR, KEY_E)
	await _all_show("seats", [PILOT, OPERATOR], "the operator behind")
	await _take_off()
	var usual_m: float = await _blown_aside("on another route", _shown.gusts()[0] as Gust)
	await _all_show("edges_at", [], "which has no cloud at the edges of the island")
	await _the_way_is_harder(usual_m)
	await _the_edges_blow_on_the_broom()
	await _the_edges_blow_on_who_walks()
	await _enter_with(3)
	await _has_the_same_clouds("who enters in the middle of it")
	_game.start_night(CYCLE, 3)
	await _all_show("edges_at", [], "the next night has none of them")
	await _close_room()
	_finish("GALE")


func _pick(ids: Array[StringName]) -> void:
	NightRoutes.pick(current_scene.get_node(^"RouteChoice") as RouteChoice, CYCLE, ids)


func _the_way_is_harder(usual_m: float) -> void:
	_arena.place(_probe.broom(), _route.global_position + Vector3.UP * 3.0, BodySnapshot.Move.LAID_OUT)
	_game.start_night(CYCLE, 2)
	_pick([&"gale"])
	var gale_m: float = await _blown_aside("in the gale", _shown.gusts()[0] as Gust)
	_equal(gale_m > usual_m * HARDER, true,
			"and it takes the same broom much farther (%.1f m, and %.1f m on another route)" % [gale_m, usual_m])


func _the_edges_blow_on_the_broom() -> void:
	await _has_the_same_clouds("the gale")
	_nobody_is_blown_into_the_abyss()
	physics_frame.connect(_watch_the_turns)
	await _moor_at_the_island()
	var blown_m: float = await _blown_aside("over the edge of the island", _cloud_in(Vector3.LEFT))
	_equal(blown_m > BLOWN_M, true, "and it takes the broom inland (%.1f m)" % blown_m)


## The host behind the kiosk and the guest in the open, as the same cloud blows.
func _the_edges_blow_on_who_walks() -> void:
	_arena.place(_probe.broom(), _lot(Vector3(0.0, 0.7, 0.0)), BodySnapshot.Move.LAID_OUT)
	_probe.broom().engage_anchor()
	await _all_show("anchored", true, "it moors in the lot")
	for slot: int in [PILOT, OPERATOR]:
		_tap(slot, KEY_E)
	await _all_show("seats", [NOBODY, NOBODY], "both get off at the island")
	var gust: Gust = _cloud_in(Vector3.RIGHT)
	var way: Vector3 = -gust.global_basis.z
	await _is_over(gust)
	_lay_out([&"expired_can"])
	_lay(0, _lot(LOOT))
	_put(PILOT, _lot(SHELTER))
	_put(GUEST, _lot(OPEN))
	await _until(func() -> bool: return _places_of(GUEST).all(
			func(at: Vector3) -> bool: return at.distance_to(_lot(OPEN)) < ARRIVED_M))
	await _comes_to_rest(_loot[0])
	var lay_at: Vector3 = _loot[0].global_position
	await _is_announced("on foot", gust, _places_of.bind(GUEST), _probe.own_place(GUEST))
	await _until(func() -> bool: return _do_all_show(gust, CrossingProbe.RESTS))
	await _wait(0.5)
	var carried_m: float = _least_along(_places_of(GUEST), _lot(OPEN), way)
	_equal(carried_m > CARRIED_M, true, "then every game shows it carry the guest inland (%.1f m)" % carried_m)
	var loot_m: float = (_loot[0].global_position - lay_at).dot(way)
	_equal(loot_m > LOOT_MOVED_M, true, "and the loot (%.1f m)" % loot_m)
	var sheltered_m: float = _least_along(_places_of(PILOT), _lot(SHELTER), way)
	_equal(absf(sheltered_m) < STILL_M, true, "but nobody behind the kiosk (%.2f m)" % sheltered_m)
	await _until(func() -> bool: return _have_blown.size() == CLOUDS, ROUND_SEC)
	physics_frame.disconnect(_watch_the_turns)
	_equal([_most_at_once, _have_blown.size()], [1, CLOUDS], "all of them have blown, one at a time")


func _places_of(slot: int) -> Array:
	return range(_shown.all_show("edges_at").size()).map(func(viewer: int) -> Vector3:
		return _probe.shown(viewer, slot).get("at", Vector3.INF))


func _watch_the_turns() -> void:
	var awake: Array[Node] = _shown.edge_gusts().filter(
			func(gust: Gust) -> bool: return gust.phase != Gust.Phase.REST)
	_most_at_once = maxi(_most_at_once, awake.size())
	for gust: Gust in awake:
		if gust.phase == Gust.Phase.BLOW:
			_have_blown[gust] = true


## The one that stands on that side of the lot.
func _cloud_in(side: Vector3) -> Gust:
	return _shown.edge_gusts().filter(func(gust: Gust) -> bool:
		return gust.global_basis.z.dot(side) > 0.9)[0] as Gust


func _has_the_same_clouds(when: String) -> void:
	var is_same: Callable = func() -> bool:
		var hosts: Array = _shown.shown_by(PILOT, "edges_at")
		return hosts.size() == CLOUDS and _shown.all_show("edges_at").all(func(places: Array) -> bool:
			return places.size() == CLOUDS and range(CLOUDS).all(func(index: int) -> bool:
				return places[index].distance_to(hosts[index]) < 0.01))
	await _until(is_same)
	_equal(is_same.call(), true, "%s: three clouds stand at the edges, in the same places in every game" % when)


## Each place for a cloud, tonight's or not, is on an edge, and has ground all along its wind.
func _nobody_is_blown_into_the_abyss() -> void:
	var wrong: Array[String] = []
	for spot: Node3D in get_nodes_in_group(EdgeGusts.SPOTS):
		if _has_ground(spot.global_transform * Vector3(0.0, 0.0, _route.data.gust_aside_m)):
			wrong.append("%s has ground under its cloud" % spot.name)
		for inland: int in range(1, INLAND_M + 1):
			for aside: int in range(-HALF_WIDTH_M, HALF_WIDTH_M + 1):
				if not _has_ground(spot.global_transform * Vector3(aside, 0.0, -inland)):
					wrong.append("%s has none at %d, %d" % [spot.name, inland, aside])
	_equal(wrong, [], "every cloud is over the abyss and blows along the ground, never off it")


func _has_ground(there: Vector3) -> bool:
	return not _arena.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
			there + Vector3.UP * 2.0, there + Vector3.DOWN * 5.0, WinchAim.WALL_LAYER_BIT)).is_empty()
