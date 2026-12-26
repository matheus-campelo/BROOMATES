class_name NightPool
extends RefCounted
## What a night has to bring home (GDD 3.5): 6 to 10 pieces, 1 to 3 of them highlights and
## the rest scrap. The odds here and the spawn_weight of each item keep the average piece
## near 35 coins, which the quotas count on (GDD 6.2).

## An item travels between computers as its place in this list. One without spawn_weight is
## never drawn: something else brings it, as SkyChests does the balloon chest.
const KINDS: Array[ItemData] = [
	preload("res://data/items/expired_can.tres"),
	preload("res://data/items/broken_part.tres"),
	preload("res://data/items/car_battery.tres"),
	preload("res://data/items/bottle_crate.tres"),
	preload("res://data/items/truck_horn.tres"),
	preload("res://data/items/cursed_toaster.tres"),
	preload("res://data/items/arcane_extinguisher.tres"),
	preload("res://data/items/portable_generator.tres"),
	preload("res://data/items/golden_register.tres"),
	preload("res://data/items/golden_monitor.tres"),
	preload("res://data/items/balloon_chest.tres"),
]
const FEWEST: int = 6
const MOST: int = 10
## The odds of 1, 2 and 3 highlights.
const HIGHLIGHT_ODDS: PackedFloat32Array = [0.75, 0.2, 0.05]


## No highlight comes twice in a night, and scrap is always more than half of it.
static func draw(dice: RandomNumberGenerator) -> Array[ItemData]:
	var pieces: Array[ItemData] = []
	var count: int = dice.randi_range(FEWEST, MOST)
	var highlights: Array[ItemData] = KINDS.filter(func(kind: ItemData) -> bool:
		return not kind.is_scrap)
	var scrap: Array[ItemData] = KINDS.filter(func(kind: ItemData) -> bool: return kind.is_scrap)
	for time: int in mini(1 + dice.rand_weighted(HIGHLIGHT_ODDS), (count - 1) / 2):
		pieces.append(_pick(highlights, dice))
		highlights.erase(pieces[-1])
	while pieces.size() < count:
		pieces.append(_pick(scrap, dice))
	return pieces


## What a route adds to those pieces: a highlight that they do not have yet, and scrap.
static func more(count: int, there: Array[ItemData], dice: RandomNumberGenerator) -> Array[ItemData]:
	var pieces: Array[ItemData] = []
	while pieces.size() < count:
		var is_first: bool = pieces.is_empty()
		pieces.append(_pick(KINDS.filter(func(kind: ItemData) -> bool:
			return kind.is_scrap != is_first and (kind.is_scrap or not kind in there)), dice))
	return pieces


static func _pick(kinds: Array[ItemData], dice: RandomNumberGenerator) -> ItemData:
	return kinds[dice.rand_weighted(PackedFloat32Array(kinds.map(
			func(kind: ItemData) -> float: return kind.spawn_weight)))]
