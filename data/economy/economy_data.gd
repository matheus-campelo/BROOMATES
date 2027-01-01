class_name EconomyData
extends Resource
## What the Guild pays and charges (GDD 3.3 and 6.2, CONTRACTS 4.4). A guess until the
## telemetry of M3.11. In every list, the last value also serves whatever comes after.

@export_group("By cycle")
@export var quota_2_players: PackedInt32Array
@export var quota_3_players: PackedInt32Array
@export var quota_4_players: PackedInt32Array
@export var inspection_fee: PackedInt32Array
@export var rescue_cost: PackedInt32Array
@export_group("Grimoire")
## First copy of a spell in the book, second, third.
@export var copy_worth_percent: PackedInt32Array
@export var pure_edition: float
@export var anomalous_fusion: float
@export_group("Torn pages")
@export var max_page_charges: int
@export var max_equipped_pages: int
@export_group("Risk")
## Of the coins of each piece, for each point of a route's risk after the first.
@export var route_risk_pay: float
## How dangerous each module of the island is. 1 for one that is not here.
@export var place_risk: Dictionary[StringName, int]


func route_pay(risk: int) -> float:
	return 1.0 + route_risk_pay * maxi(risk - 1, 0)
