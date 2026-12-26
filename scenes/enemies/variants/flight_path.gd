class_name FlightPath
extends NavigationRegion3D
## The ways of what flies about the island under its roofs: over any floor with enough room
## above it, which leads through the doors and around the shelves, and up or down only at both
## ends. On a map of its own, or whoever walks would keep out of the low places too.
##
## Tree: OnlineWorld > EnemySync > Air (NavigationRegion3D: Ground with a higher agent_height)

## Feet to floor. A door is 3.5 m high, and agent_height is what a pigeon needs up here.
const CRUISE_M: float = 2.0
## How many metres under a place its floor may be, and how far beside: a nest lies on a shelf.
const DOWN_M: int = 4
const ASIDE_M: float = 3.0
## Over the edge of what it lands on.
const OVER_M: float = 0.5
## Where it goes from under a shelf, or from the floor.
const LOW_M: float = 0.9

var _map: RID


func _enter_tree() -> void:
	_map = NavigationServer3D.map_create()
	NavigationServer3D.map_set_cell_size(_map, navigation_mesh.cell_size)
	NavigationServer3D.map_set_cell_height(_map, navigation_mesh.cell_height)
	NavigationServer3D.map_set_active(_map, true)
	set_navigation_map(_map)


func _exit_tree() -> void:
	NavigationServer3D.free_rid(_map)


## To the place itself, however high it is. Empty when no way leads there.
func to_place(from: Vector3, place: Vector3) -> PackedVector3Array:
	var way: PackedVector3Array = _between(from, floor_by(place))
	if not way.is_empty():
		way.append(Vector3(way[-1].x, maxf(place.y + OVER_M, way[-1].y), way[-1].z))
		way.append(place)
	return way


## To the floor that is nearest to that place. Empty when no way leads there.
func to_floor(from: Vector3, place: Vector3) -> PackedVector3Array:
	var ground: Vector3 = floor_by(place)
	var way: PackedVector3Array = _between(from, ground)
	if not way.is_empty():
		way.append(ground)
	return way


## INF where there is none but the roof over that place.
func floor_by(place: Vector3) -> Vector3:
	var best: Vector3 = Vector3.INF
	for down: int in DOWN_M:
		var ground: Vector3 = NavigationServer3D.map_get_closest_point(_map, place + Vector3.DOWN * down)
		if ground.y < place.y + OVER_M and _aside(ground, place) < _aside(best, place):
			best = ground
	return best


func _between(from: Vector3, ground: Vector3) -> PackedVector3Array:
	var start: Vector3 = floor_by(from)
	if _aside(start, from) > ASIDE_M or not ground.is_finite():
		return []
	var way: PackedVector3Array = NavigationServer3D.map_get_path(_map, start, ground, true)
	if way.is_empty() or not way[-1].is_equal_approx(ground):
		return []
	for index: int in way.size():
		way[index].y += CRUISE_M
	way.insert(0, Vector3(start.x, maxf(from.y, start.y + LOW_M), start.z))
	return way


static func _aside(one: Vector3, other: Vector3) -> float:
	return Vector2(one.x - other.x, one.z - other.z).length()
