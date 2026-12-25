class_name CosmeticData
extends Resource
## A hat or a beard that the group can have (GDD 6.3, CONTRACTS 4). The two that cost
## nothing and ask for nothing are what every wizard comes with.

@export var id: StringName
@export var display_name: String
## &"hat" or &"beard", the slots that fly off in a tumble.
@export var slot: StringName = &"hat"
@export var cost: int = 0
## What earns it, for one that no coins buy; empty for the others.
@export var unlock_hint: String = ""
## Null while it is only a name and a price (M3.11).
@export var mesh_scene: PackedScene
