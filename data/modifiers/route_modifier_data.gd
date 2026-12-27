class_name RouteModifierData
extends Resource
## One thing that makes a route harder tonight (GDD 4.2, CONTRACTS 4 and 7.11). The Star Map
## shows it and counts its risk, and RouteChoice.tonight is what it does to the raid. As it is
## here, an effect changes nothing.

@export var id: StringName
@export var display_name: String
## As the Star Map shows it, in one short line.
@export var description: String
## As Rádio Fenda FM tells it once the broom leaves, in two short lines.
@export_multiline var announcement: String
## 1 or 2. A route's risk is the sum of its modifiers'.
@export_range(1, 2) var risk: int = 1
## The cycle from which the Guild offers it.
@export var tier_min: int = 1
@export_group("Effects")
## Of the coins that each piece of loot is worth.
@export var loot_value_mult: float = 1.0
## How much of a blow each piece bears: half of it, and every blow takes twice the integrity.
@export var loot_integrity_mult: float = 1.0
@export var extra_loot: int = 0
@export var pigeon_flock_bonus: int = 0
@export var extra_inspectors: int = 0
@export var extra_mannequins: int = 0
## Only lanterns and toasters light the island, and the Guild lends each wizard a lantern.
@export var blackout_enabled: bool = false
## Of the push of every gust, on the way and at the edges.
@export var gust_strength_mult: float = 1.0
## How many clouds blow at the edges of the island.
@export var edge_gusts: int = 0


static func risk_of(modifiers: Array) -> int:
	return modifiers.reduce(func(sum: int, modifier: RouteModifierData) -> int:
		return sum + modifier.risk, 0)


## All that they do to one night. None of them, and it is a night like any other.
static func joined(modifiers: Array) -> RouteModifierData:
	var all: RouteModifierData = RouteModifierData.new()
	for modifier: RouteModifierData in modifiers:
		all.loot_value_mult *= modifier.loot_value_mult
		all.loot_integrity_mult *= modifier.loot_integrity_mult
		all.extra_loot += modifier.extra_loot
		all.pigeon_flock_bonus += modifier.pigeon_flock_bonus
		all.extra_inspectors += modifier.extra_inspectors
		all.extra_mannequins += modifier.extra_mannequins
		all.blackout_enabled = all.blackout_enabled or modifier.blackout_enabled
		all.gust_strength_mult *= modifier.gust_strength_mult
		all.edge_gusts += modifier.edge_gusts
	return all
