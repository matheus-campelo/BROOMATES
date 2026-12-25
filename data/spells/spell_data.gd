class_name SpellData
extends Resource
## One spell of GDD 3.4 (schema in CONTRACTS 4).

@export var id: StringName
@export var display_name: String
## &"everyday" or &"post_apoc": what the synergy of the grimoire counts.
@export var theme: StringName
## Coins for the first copy in the book, before synergy.
@export var base_value: int
## Seconds before whoever cast it can cast anything again.
@export var cooldown: float
## The most charges of it that the group has in one night.
@export var max_charges: int
## Metres within which enemies hear it. The noise system of M3.6 reads it.
@export var noise_radius: float
## The SpellEffect that finds what it hits, does it and shows it.
@export var scene_effect: PackedScene


func theme_name() -> String:
	return "Pós-Apocalíptico" if theme == &"post_apoc" else "Cotidiano"
