class_name SpellData
extends Resource
## One spell of GDD 3.4 (schema in CONTRACTS 4).

@export var id: StringName
@export var display_name: String
## &"everyday" or &"post_apoc": what the synergy of the grimoire counts.
@export var theme: StringName
## Coins for the first copy in the book, before synergy.
@export var base_value: int


func theme_name() -> String:
	return "Pós-Apocalíptico" if theme == &"post_apoc" else "Cotidiano"
