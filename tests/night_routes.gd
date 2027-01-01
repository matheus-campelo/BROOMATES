class_name NightRoutes
extends RefCounted
## The routes of the Star Map for the checks (docs/CONTRACTS.md 7.11): puts to sleep what they do
## to a night, wakes it again, and picks one by name.

## Of RouteModifierData: all that is exported from there on is what a route does.
const EFFECTS: String = "Effects"

## What each modifier does, for as long as none does anything.
var _asleep: Dictionary[RouteModifierData, Dictionary] = {}
var _economy: EconomyData = EconomyManagerNode.DATA
var _pay: float = _economy.route_risk_pay


func calm() -> void:
	_economy.route_risk_pay = 0.0
	var none: RouteModifierData = RouteModifierData.new()
	var fields: Array[Dictionary] = none.get_property_list()
	var first: int = fields.find_custom(func(field: Dictionary) -> bool: return field["name"] == EFFECTS) + 1
	for modifier: RouteModifierData in RouteChoice.MODIFIERS:
		_asleep[modifier] = {}
		for field: Dictionary in fields.slice(first):
			_asleep[modifier][field["name"]] = modifier.get(field["name"])
			modifier.set(field["name"], none.get(field["name"]))


func wake() -> void:
	_economy.route_risk_pay = _pay
	for modifier: RouteModifierData in _asleep:
		for field: StringName in _asleep[modifier]:
			modifier.set(field, _asleep[modifier][field])
	_asleep.clear()


## The group picks the first draw that has a route of these in this cycle.
static func pick(choice: RouteChoice, cycle: int, ids: Array[StringName]) -> void:
	for draw: int in 1000:
		var routes: Array[Array] = RouteChoice.routes_of(draw, cycle)
		for index: int in routes.size():
			if routes[index].map(func(modifier: RouteModifierData) -> StringName: return modifier.id) == ids:
				choice._tell(draw, index)
				return
