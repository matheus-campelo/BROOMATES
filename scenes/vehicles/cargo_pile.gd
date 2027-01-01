class_name CargoPile
extends RefCounted
## Where each thing lies in the basket: near the side it weighs on, so that the load shows
## why the broom leans, and next to what is there already while there is room for it.

## A metre away from its own side is as bad as this much higher up.
const SIDE_WORTH: float = 0.8
## A pile sinks into itself so as not to be higher than this, or nobody aboard sees the way.
const MOST_HEIGHT_M: float = 1.45
## Worse than any pile: with its middle over nothing it would seem to float.
const FLOATS: float = 10.0
## Side by side and not on top of each other, though their edges touch.
const TOUCH_M: float = 0.03


## Where the origin of each thing goes, from the middle of the basket's floor, for the
## bounds of each in its own space and the side it weighs on, the first one in first.
## The rim is the one of BroomLook.get_rim().
static func arrange(bounds: Array[AABB], sides_m: Array[float], rim: Vector3) -> Array[Vector3]:
	var lying: Array[AABB] = []
	for index: int in bounds.size():
		lying.append(_lay(bounds[index].size, sides_m[index], rim, lying))
	var sink: float = 1.0
	for box: AABB in lying:
		if box.end.y > MOST_HEIGHT_M:
			sink = minf(sink, maxf(MOST_HEIGHT_M - box.size.y, 0.0) / box.position.y)
	var places: Array[Vector3] = []
	for index: int in bounds.size():
		places.append(lying[index].position * Vector3(1.0, sink, 1.0) - bounds[index].position)
	return places


static func _lay(size: Vector3, side_m: float, rim: Vector3, lying: Array[AABB]) -> AABB:
	var half: float = size.x * 0.5
	# What is too big sits on the walls instead, with its middle still over the basket.
	var is_inside: bool = half <= rim.x and size.z <= 2.0 * rim.z
	var reach: float = rim.x - half if is_inside else minf(half, rim.x)
	var home: float = signf(side_m) * reach
	var spots: Array[float] = [home, -reach, reach]
	for other: AABB in lying:
		spots.append(clampf(other.position.x - half, -reach, reach))
		spots.append(clampf(other.end.x + half, -reach, reach))
		spots.append(clampf(other.get_center().x, -reach, reach))
	var best: AABB = AABB()
	var least: float = INF
	for spot: float in spots:
		var box: AABB = AABB(
				Vector3(spot - half, 0.0 if is_inside else rim.y, -size.z * 0.5), size)
		var is_held: bool = true
		for other: AABB in lying:
			if (box.position.x < other.end.x - TOUCH_M and other.position.x < box.end.x - TOUCH_M
					and other.end.y > box.position.y):
				box.position.y = other.end.y
				is_held = spot > other.position.x and spot < other.end.x
		var cost: float = (box.position.y + SIDE_WORTH * absf(spot - home)
				+ (0.0 if is_held else FLOATS))
		if cost < least:
			best = box
			least = cost
	return best
