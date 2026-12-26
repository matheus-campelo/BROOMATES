class_name NoiseData
extends Resource
## How far enemies hear what has no data of its own (GDD 5.1, schema in CONTRACTS 4). The
## radius of an item is in its ItemData, and that of a spell in its SpellData.

## Metres.
@export var horn_m: float
@export var bait_m: float
@export var copying_m: float
@export var sprint_m: float
## Faster than this along the ground, a wizard runs: over a brisk walk, and under a run with
## something light in hands.
@export var sprint_from_mps: float
## Copying and running go on, and are heard again this often.
@export var repeat_s: float
