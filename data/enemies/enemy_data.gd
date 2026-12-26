class_name EnemyData
extends Resource
## One kind of enemy (GDD 5.1, schema in CONTRACTS 4). A guess until the telemetry of M3.11.

@export_group("Going about")
## Metres per second: on its rounds, and running to a noise right beside it. A fainter
## noise is worth a speed in between.
@export var patrol_mps: float
@export var hurry_mps: float
## How far from its post its rounds take it.
@export var patrol_m: float
## How long it stands and looks around between two walks.
@export var idle_s: float
## Something is in the way when a walk takes longer than this.
@export var give_up_s: float
@export_group("Knocks")
## How long it stays down after a push or a cart.
@export var knocked_s: float
## What stuns only small ones, such as the toast, stuns this one.
@export var is_small: bool
