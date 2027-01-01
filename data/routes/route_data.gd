class_name RouteData
extends Resource
## How far the night's island is and what lies on the way (CONTRACTS 4.5). A crossing
## takes 45 to 60 s (GDD 2.2) with the broom that flies today: another way to fly
## needs other distances and forces here and nothing else. A leg is the way from one ring
## to the next.

## Metres between the two landing pads, along -Z.
@export var distance_m: float
## How much higher the island's pad is than the one at home.
@export var climb_m: float
@export_group("Rings")
@export var ring_count: int
## The first ring is this far from the pad at home, and the last one from the island's.
@export var ring_margin_m: float
## How far the rings swing to each side of the straight line between the pads.
@export var ring_swing_m: float
## How high above that line they hang.
@export var ring_lift_m: float
## Whoever goes through one no farther than this from straight gets its push, m/s2 for
## that long.
@export var ring_align_deg: float
@export var ring_push: float
@export var ring_push_s: float
@export_group("Debris")
@export var debris_per_leg: int
## How far from the line between two rings they float: whoever flies along it hits none.
@export var debris_near_m: float
@export var debris_far_m: float
## Times the size of the model.
@export var debris_smallest: float
@export var debris_largest: float
@export var debris_turn_deg_s: float
@export_group("Balloon chests")
@export var chest_count: int
## How far to the side of the line between two rings they hang, within reach of the winch.
@export var chest_aside_m: float
@export_group("Gusts")
## Each one on a leg of its own.
@export var gust_count: int
## How far to the side of that line the cloud waits, and how far its wind goes.
@export var gust_aside_m: float
@export var gust_reach_m: float
## From one edge of the wind to the other.
@export var gust_width_m: float
## m/s2, for a broom that does not resist the wind at all.
@export var gust_push: float
@export var gust_rest_s: float
## The cloud draws breath, seen and heard, before there is any force.
@export var gust_warn_s: float
@export var gust_blow_s: float
@export_group("Raid")
## From the first landing until the Arcane Storm arrives (GDD 2.2).
@export var raid_s: float
## The last of those seconds, in which the storm builds up (StormBuildUp).
@export var storm_build_s: float
## How much of the light of a blackout is on the island by the time it arrives.
@export_range(0.0, 1.0) var storm_darkness: float


## Where the island's pad is, seen from the one at home.
func island_offset() -> Vector3:
	return Vector3(0.0, climb_m, -distance_m)


## Where each ring is, seen from the pad at home: the same on every computer.
func ring_offsets() -> Array[Vector3]:
	var offsets: Array[Vector3] = []
	for index: int in ring_count:
		var way: float = float(index) / maxf(ring_count - 1.0, 1.0)
		var ahead: float = lerpf(ring_margin_m, distance_m - ring_margin_m, way)
		offsets.append(island_offset() * (ahead / distance_m)
				+ Vector3(sin(way * TAU) * ring_swing_m, ring_lift_m, 0.0))
	return offsets


func half_raid_s() -> int:
	return int(raid_s * 0.5)


## From 0, with all of storm_build_s to go, to 1, when the storm is here.
func storm_level(seconds_left: float) -> float:
	return clampf(1.0 - seconds_left / storm_build_s, 0.0, 1.0)


func gust_cycle_s() -> float:
	return gust_rest_s + gust_warn_s + gust_blow_s
