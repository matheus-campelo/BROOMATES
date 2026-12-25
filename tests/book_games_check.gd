@abstract
class_name BookGamesCheck
extends BroomGamesCheck
## Base of the checks that play with the night's grimoire in several real games: who has
## it, what the altars give and where it falls.

const LIT: SpellAltar.State = SpellAltar.State.LIT
const COPYING: SpellAltar.State = SpellAltar.State.COPYING
const DARK: SpellAltar.State = SpellAltar.State.DARK
## Under the training pit, a metre from its northern edge.
const UNDER_THE_PIT: Vector3 = Vector3(12.5, -11.0, 11.0)
const OVER_THE_PIT: Vector3 = Vector3(12.5, 0.1, 11.0)

var _game: GameManagerNode
var _economy: EconomyManagerNode
var _altars: Array[Node] = []


func _new_probe() -> WinchProbe:
	return BookProbe.new()


func _enter_with(players: int) -> void:
	await super(players)
	_game = root.get_node(^"GameManager") as GameManagerNode
	_economy = root.get_node(^"EconomyManager") as EconomyManagerNode
	_altars = get_nodes_in_group(SpellAltar.GROUP)


## The clock of a game that hears of the fall late may already have run a little.
func _floats(text: String) -> void:
	await _until(func() -> bool: return not "" in _probe.all_show("clock"))
	_equal(_probe.all_show("clock").all(func(clock: String) -> bool:
		return clock in ["1:00", "0:59", "0:58"]), true, "%s (%s)" % [text, _probe.all_show("clock")])
	await _until(func() -> bool: return _book().y > 0.7)
	_equal(_book().y > 0.7, true, "and comes up to where they are")


func _falls(faller: int, fall: RescueSync.Fall) -> Array:
	return range(4).map(func(slot: int) -> RescueSync.Fall:
		return fall if slot == faller else RescueSync.Fall.NONE)


func _held_by(slot: int, text: String) -> void:
	await _all_show("holders", [NOBODY, NOBODY, slot], text)


func _drop(there: Vector3) -> void:
	_probe.crate(WinchProbe.BOOK).global_position = there


## As the host puts back whoever fell.
func _put(slot: int, there: Vector3) -> void:
	var crew: WizardCrew = _probe.crew()
	(current_scene.get_node(^"GreyboxArena") as GreyboxArena).place_wizard(crew.wizard_at(slot), there)


func _put_beside_altar(slot: int, altar: int) -> void:
	_put(slot, _altar(altar) + Vector3(0.0, 0.1, 1.9))


## Walks to the book from there, due north or south of it, and takes it.
func _take_from(slot: int, there: Vector3) -> void:
	_put(slot, there)
	await _until(func() -> bool: return _probe.own_place(slot).distance_to(there) < 0.5)
	await _walk_to(slot, _book(), 1.5, 9.0)
	await _tap(slot, KEY_E)


func _state_of(altar: int) -> SpellAltar.State:
	return (_altars[altar] as SpellAltar).state


func _altar(index: int) -> Vector3:
	return (_altars[index] as Node3D).global_position


func _book() -> Vector3:
	return _probe.crate(WinchProbe.BOOK).global_position


func _pedestal() -> Vector3:
	return (current_scene.get_node(^"BookStand") as Node3D).global_position
