class_name ItemData
extends Resource
## A thing the group brings home to sell (GDD 3.3, CONTRACTS 4).

@export var id: StringName
@export var display_name: String
## Coins for one that is whole.
@export var base_value: int
@export var weight_kg: float
@export var requires_two_hands: bool
@export var is_metal: bool
@export var is_scrap: bool
## The Pombo Mutante steals it.
@export var is_shiny: bool
## A hit above this (m/s) takes some of its integrity.
@export var impact_damage_speed: float = 4.0
## How far enemies hear it, in metres.
@export var noise_on_carry: float
@export var noise_on_break: float = 15.0
@export var noise_on_use: float
## How often the draw of a night picks it, next to the others of its sort: scrap or
## highlight (NightPool).
@export var spawn_weight: float = 1.0
## Its shape, a CollisionShape3D with the meshes as children, so that both travel together.
@export var mesh_scene: PackedScene
