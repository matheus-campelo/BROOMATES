class_name CrossingLayout
extends RefCounted
## What waits between the rings on one night, seen from the pad at home (GDD 4.3): the same
## on every computer for the same seed. The line from one ring to the next is always free.

## Out of the middle of a leg, where its gust and its chest are.
const NEAR_A_RING: float = 0.15
const NEAR_THE_MIDDLE: float = 0.35

## How each piece of debris floats at first, and how large it is.
var debris: Array[Transform3D] = []
var sizes: PackedFloat32Array = []
## The clouds, which blow along their -Z.
var gusts: Array[Transform3D] = []
var chests: Array[Vector3] = []


func _init(data: RouteData, night_seed: int) -> void:
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = night_seed
	var rings: Array[Vector3] = data.ring_offsets()
	var legs: Array[int] = []
	legs.assign(range(rings.size() - 1))
	IslandLayout.shuffle(legs, dice)
	# The gusts from the front and the chests from the back: with fewer gusts than legs,
	# one chest at least hangs in still air.
	for place: int in legs.size():
		var from: Vector3 = rings[legs[place]]
		var to: Vector3 = rings[legs[place] + 1]
		var aside: Vector3 = (to - from).cross(Vector3.UP).normalized() * (
				1.0 if dice.randf() < 0.5 else -1.0)
		var middle: Vector3 = from.lerp(to, 0.5)
		if place < data.gust_count:
			gusts.append(Transform3D(Basis.looking_at(aside), middle - aside * data.gust_aside_m))
		if place >= legs.size() - data.chest_count:
			chests.append(middle + aside * data.chest_aside_m)
		_strew(data, from, to, dice)


## All around the line, each as far from the others as they can be.
func _strew(data: RouteData, from: Vector3, to: Vector3, dice: RandomNumberGenerator) -> void:
	var way: Vector3 = (to - from).normalized()
	var off: Vector3 = way.cross(Vector3.UP).normalized().rotated(way, dice.randf() * TAU)
	for index: int in data.debris_per_leg:
		var ahead: float = dice.randf_range(NEAR_A_RING, NEAR_THE_MIDDLE)
		if index % 2 == 1:
			ahead = 1.0 - ahead
		var tilt: Basis = Basis.from_euler(Vector3(dice.randf(), dice.randf(), dice.randf()) * TAU)
		debris.append(Transform3D(tilt, from.lerp(to, ahead)
				+ off.rotated(way, TAU * index / data.debris_per_leg)
				* dice.randf_range(data.debris_near_m, data.debris_far_m)))
		sizes.append(dice.randf_range(data.debris_smallest, data.debris_largest))
