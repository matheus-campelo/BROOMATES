class_name EnemyData
extends Resource
## One kind of enemy (GDD 5.1, schema in CONTRACTS 4). A guess until the telemetry of M3.11.

@export_group("The night")
## How many of them there are each night (NightEnemies), and the group of the places where
## they start, one each.
@export var per_night: int
@export var spots: StringName
@export_group("Eyes")
## How far it sees, and how wide in front of it.
@export var sight_m: float
@export_range(0.0, 360.0) var sight_deg: float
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
