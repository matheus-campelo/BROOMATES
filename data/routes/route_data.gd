class_name RouteData
extends Resource
## How far the night's island is and what lies on the way (CONTRACTS 4.6). A crossing
## takes 45 to 60 s (GDD 2.2) with the broom that flies today: another way to fly
## needs another distance here and nothing else.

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
@export_group("Raid")
## From the first landing until the Arcane Storm arrives (GDD 2.2).
@export var raid_s: float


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
