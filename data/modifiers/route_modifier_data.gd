class_name RouteModifierData
extends Resource
## One thing that makes a route harder tonight (GDD 4.2, CONTRACTS 4). The Star Map shows
## it and counts its risk; what it does to the night is M3.4's.

@export var id: StringName
@export var display_name: String
## As the Star Map shows it, in one short line.
@export var description: String
## 1 or 2. A route's risk is the sum of its modifiers'.
@export_range(1, 2) var risk: int = 1
## The cycle from which the Guild offers it.
@export var tier_min: int = 1


static func risk_of(modifiers: Array) -> int:
	return modifiers.reduce(func(sum: int, modifier: RouteModifierData) -> int:
		return sum + modifier.risk, 0)
