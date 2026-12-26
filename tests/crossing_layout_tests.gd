class_name CrossingLayoutTests
extends RefCounted
## What waits between the rings over many nights. Called by tests/run_tests.gd.
## Intent: docs/GDD.md 4.3 (debris to steer around, gusts and chests on the way there) and
## docs/CONTRACTS.md 7.1, where every computer works the night out of the same number.

const NIGHTS: int = 300
const ROUTE: RouteData = preload("res://data/routes/parking_lot.tres")
const DEBRIS: PackedScene = preload("res://assets/models/crossing_floating_debris.glb")
## From the middle of a broom to its tip (broom.tscn).
const HULL_M: float = 1.7


static func run(equal: Callable) -> void:
	var model: Node = DEBRIS.instantiate()
	var look_m: float = (model.find_children("*", "MeshInstance3D", true, false)[0]
			as MeshInstance3D).get_aabb().size.length()
	model.free()
	var rings: Array[Vector3] = ROUTE.ring_offsets()
	var skies: Dictionary[Array, bool] = {}
	var changes: int = 0
	var off_the_way: int = 0
	var blocked: int = 0
	var windless_chests: int = NIGHTS
	for night: int in NIGHTS:
		var sky: CrossingLayout = CrossingLayout.new(ROUTE, night)
		changes += int(sky.debris != CrossingLayout.new(ROUTE, night).debris)
		skies[sky.debris] = true
		for gust: Transform3D in sky.gusts:
			var ahead: Vector3 = gust.origin - gust.basis.z * ROUTE.gust_aside_m
			off_the_way += int(_off_the_line(rings, ahead) > 0.1)
		for index: int in sky.debris.size():
			var reach_m: float = look_m * 0.5 * sky.sizes[index]
			blocked += int(_off_the_line(rings, sky.debris[index].origin) < reach_m + HULL_M)
		var in_wind: int = sky.chests.filter(func(chest: Vector3) -> bool:
			return sky.gusts.any(func(gust: Transform3D) -> bool:
				return chest.distance_to(gust.origin) < ROUTE.gust_reach_m)).size()
		windless_chests = mini(windless_chests, sky.chests.size() - in_wind)
	equal.call([changes, skies.size()], [0, NIGHTS],
			"the crossing is the same for the same number and another one every night")
	equal.call(off_the_way, 0, "every gust blows across the line between two rings")
	equal.call(blocked, 0, "and no debris is ever in the way of who flies straight along it")
	equal.call(windless_chests >= 1, true, "and one chest at least hangs out of the wind")


static func _off_the_line(rings: Array[Vector3], place: Vector3) -> float:
	var nearest_m: float = INF
	for leg: int in rings.size() - 1:
		nearest_m = minf(nearest_m, place.distance_to(
				Geometry3D.get_closest_point_to_segment(place, rings[leg], rings[leg + 1])))
	return nearest_m
