@abstract
class_name LootGamesCheck
extends BookGamesCheck
## Base of the checks of the night's loot in several real games: which pieces there are
## tonight, where they are and who picks one up.

## In the north of the yard, for the pieces that would be in the way.
const AWAY: Vector3 = Vector3(-6.0, 0.6, -6.0)

var _arena: GreyboxArena
var _loot: Array[LootItem] = []


func _enter_with(players: int) -> void:
	await super(players)
	_arena = current_scene.get_node(^"GreyboxArena") as GreyboxArena
	_loot = _sync().loot


func _sync() -> LootSync:
	return current_scene.get_node(^"LootSync") as LootSync


## These instead of what the host drew, so that the coins of a check are known.
func _lay_out(names: Array[StringName]) -> void:
	var night: Array[ItemData] = []
	for item_name: StringName in names:
		night.append(load("res://data/items/%s.tres" % item_name) as ItemData)
	_sync().lay_out(night)


## Those first, and the same blank for every other piece there may be: the loot of a longer
## night and the chests of the way (SkyChests).
func _and_the_rest(first: Array, blank: Variant) -> Array:
	return range(_loot.size()).map(func(index: int) -> Variant:
		return first[index] if index < first.size() else blank)


func _lay(index: int, there: Vector3) -> void:
	_arena.place(_loot[index], there, BodySnapshot.Move.LAID_OUT)


## A place in the parking lot, which is the same every night.
func _lot(there: Vector3) -> Vector3:
	return (current_scene.get_node(^"Route/Island") as Node3D).to_global(there)


## Which pieces, in the words of a report, and that nothing happened to them yet.
func _every_game_has_them_whole(text: String) -> void:
	await _all_show("kinds", _loot.map(func(item: LootItem) -> StringName:
		return item.data.id if item.data != null else &""), text)
	await _all_show("loot", _loot.map(func(item: LootItem) -> int:
		return item.data.base_value if item.data != null else 0), "at what they are worth")


## Each piece at a loot spot of its own, in every game.
func _is_laid_out() -> bool:
	var pieces: int = _loot.filter(func(item: LootItem) -> bool: return item.data != null).size()
	return _probe.all_show("loot_at").all(func(places: Array) -> bool:
		var taken: Dictionary[Node, bool] = {}
		for place: Vector3 in places.slice(0, pieces):
			for spot: Node in get_nodes_in_group(LootSync.SPOTS):
				if place.distance_to((spot as Node3D).global_position) < 0.4:
					taken[spot] = true
		return taken.size() == pieces)


## It lies alone before that player, wherever they face, who picks it up with E. The key
## waits for their own game to show both there: until then the prompt is about the last place.
func _take(slot: int, index: int, there: Vector3, prompt: String) -> void:
	for other: int in _loot.size():
		if other != index and _loot[other].global_position.distance_to(there) < 5.0:
			_lay(other, AWAY + Vector3(other * 1.5, 0.0, 0.0))
	# E takes whatever is closest, and a fall throws a hat and a beard at random.
	(_probe as BookProbe).put_aside_hats_and_beards.rpc_id(_net.peer_at(slot), AWAY)
	_put(slot, there)
	await _until(func() -> bool: return _probe.own_place(slot).distance_to(there) < 0.3)
	var hands: CarryHands = CarryHands.of(_probe.crew().wizard_at(slot))
	_lay(index, hands.global_transform * Vector3(0.0, 0.5, -1.1))
	await _until(func() -> bool:
		return _probe.shown_by(slot, "loot_at")[index].distance_to(_loot[index].global_position) < 0.1)
	await _shows(slot, "prompt", "[E] Pegar " + _loot[index].data.display_name)
	await _tap(slot, KEY_E)
	await _shows(slot, "prompt", prompt)
