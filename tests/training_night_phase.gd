class_name TrainingNightPhase
extends RefCounted
## The part of local_training_check about which night it is: P1 picks the Daily Expedition at
## the Star Map, which the pair then flies, and the radio talks of it and of the route. P1
## also changes hats at the mirror. None of these nights is in the economy log.
## Intent: docs/PROGRESS.md M3 ("funciona nesse treino, com um e com dois jogadores") and M3.11,
## docs/CONTRACTS.md 7.11, 7.16 and 8.1.

var _check: TrainingGamesCheck
var _world: Node
var _log: String = "user://training_log_%d.csv" % OS.get_process_id()


func _init(check: TrainingGamesCheck) -> void:
	_check = check
	_world = check.current_scene
	EconomyLog.path = _log


func picks_the_daily(p1: WizardPlayer) -> void:
	var map: StarMap = _world.get_node(^"HubIsland/Office/StarMap") as StarMap
	var own: Array = _rooms()
	await _goes_to(p1, map.point)
	for route: int in RouteChoice.DAILY:
		await _check._tap_key(KEY_E)
	var title: String = (map.get_node(^"Screen/Title") as Label3D).text
	_check._equal([title.left(10), _rooms() == own, _news()], ["DIÁRIA DE ", false, RadioFenda.DAILY],
			"P1 picks the Daily Expedition, with its own island, and the radio talks of it")


## The hat of the host's own save. Nobody here is a guest, so no guest's look is kept.
func wears_a_cone(p1: WizardPlayer) -> void:
	var economy: EconomyManagerNode = _check.root.get_node(^"EconomyManager") as EconomyManagerNode
	var stand: CosmeticStand = _check.get_nodes_in_group(CosmeticStand.GROUP).filter(
			func(there: CosmeticStand) -> bool: return there.cosmetic.id == &"traffic_cone")[0]
	economy.unlock_cosmetic(&"traffic_cone")
	await _goes_to(p1, stand.point)
	await _check._tap_key(KEY_E)
	_check._equal([stand.is_worn, economy.cosmetics_equipped.get(&"hat"), economy.looks_of_guests],
			[true, &"traffic_cone", {}], "P1 wears another hat, which is the host's to keep")
	await _check._tap_key(KEY_E)
	_check._equal(stand.is_worn, false, "and takes it off")


func is_on_the_radio(route: Array[StringName], who: String) -> void:
	_check._equal(_news(), "\n".join(route.map(func(id: StringName) -> String:
		return (load("res://data/modifiers/%s.tres" % id) as RouteModifierData).announcement)),
			"%s the news of the route on the radio" % who)


func is_not_logged() -> void:
	_check._equal(FileAccess.file_exists(_log), false, "a night of training is not in the log")


func _goes_to(p1: WizardPlayer, point: Interactable) -> void:
	_check._place(p1, point.global_position + Vector3(0.0, -0.8, -0.9))
	await _check._ticks(3)


func _rooms() -> Array:
	return (_world.get_node(^"Route") as Route).island_builder.built_modules.map(
			func(room: Node3D) -> Vector3: return room.position)


func _news() -> String:
	return (_check.get_nodes_in_group(RadioFenda.RADIOS)[0].get_node(^"News") as SignBoard).body
