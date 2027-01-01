class_name CrossingLookTests
extends RefCounted
## What the crossing tells a pilot who only looks. Called by tests/run_tests.gd.
## Intent: docs/GDD.md 4.3 and docs/progress/m4.md M4.5b ("aviso da rajada lido antes de ela
## chegar"), and the bug that M4.5b fixed: a ring left behind looked like the next one,
## because its frame hid the part that changes color.

const ROUTE: RouteData = preload("res://data/routes/parking_lot.tres")
const GUST: PackedScene = preload("res://scenes/world/gust.tscn")
const RING: PackedScene = preload("res://scenes/world/route_ring.tscn")
const TICK_S: float = 1.0 / 60.0
## Time to see it and steer away: half of the whole breath.
const IN_TIME_S: float = 1.0
const DARK: float = 0.05
const LIT: float = 0.6
## Of the lit part that the frame must leave in sight, seen from straight ahead.
const IN_SIGHT_M: float = 0.1


static func run(tree: SceneTree, equal: Callable) -> void:
	_cheeks_light_up_before_the_wind(tree, equal)
	_a_passed_ring_looks_different(tree, equal)


static func _cheeks_light_up_before_the_wind(tree: SceneTree, equal: Callable) -> void:
	var gust: Gust = GUST.instantiate() as Gust
	gust.data = ROUTE
	tree.root.add_child(gust)
	var ahead: Vector3 = Vector3.FORWARD * ROUTE.gust_aside_m
	var lit_s: float = 0.0
	var warned_s: float = -1.0
	var darkest: float = 1.0
	for tick: int in int(ROUTE.gust_cycle_s() / TICK_S):
		gust.run(tick * TICK_S)
		darkest = minf(darkest, gust.glow())
		lit_s = lit_s + TICK_S if gust.glow() > LIT else 0.0
		if gust.wind_at(ahead) != Vector3.ZERO:
			warned_s = lit_s
			break
	equal.call([darkest < DARK, warned_s >= IN_TIME_S], [true, true],
			"a resting cloud is dark, and its cheeks are lit well before it blows (%.2f s)" % warned_s)
	gust.run(ROUTE.gust_cycle_s() - 1.0)
	equal.call(gust.glow() < DARK, true, "and they go out with its breath")
	gust.free()


static func _a_passed_ring_looks_different(tree: SceneTree, equal: Callable) -> void:
	var sky: Node3D = Node3D.new()
	sky.add_user_signal("ring_passed")
	var rings: RingSequence = RingSequence.new()
	for index: int in 3:
		rings.add_child(RING.instantiate())
	sky.add_child(rings)
	tree.root.add_child(sky)
	sky.emit_signal(&"ring_passed", 0, null)
	var looks: Array[StandardMaterial3D] = []
	for ring: Node in rings.get_children():
		looks.append((ring.get_node(^"Visual/Light") as MeshInstance3D).material_override)
	equal.call([looks[0].emission != looks[1].emission,
			looks[1].emission_energy_multiplier > looks[2].emission_energy_multiplier], [true, true],
			"a passed ring has another color, and the next one shines more than those after it")
	var frame_m: float = _opening_m(rings.get_child(0).get_node(^"Visual/Frame") as MeshInstance3D)
	var light_m: float = _opening_m(rings.get_child(0).get_node(^"Visual/Light") as MeshInstance3D)
	equal.call(frame_m - light_m > IN_SIGHT_M, true,
			"and its frame, open %.2f m, does not hide what shows it (%.2f m)" % [frame_m, light_m])
	sky.free()


## From the axis of the ring to the nearest point of that part.
static func _opening_m(part: MeshInstance3D) -> float:
	var nearest: float = INF
	for point: Vector3 in part.mesh.get_faces():
		nearest = minf(nearest, Vector2(point.x, point.y).length())
	return nearest
