@abstract
class_name EnemyGamesCheck
extends SpellGamesCheck
## Base of the checks with an enemy in several real games: where each one shows it, what it
## does there and which way a wizard looks.

const ALIKE_M: float = 0.2

var _shown: EnemyProbe
var _arena: GreyboxArena
## The one that the check is about, and its number in EnemySync.
var _enemy: BaseEnemy
var _number: int


func _new_probe() -> WinchProbe:
	_shown = EnemyProbe.new()
	return _shown


func _enter_with(players: int) -> void:
	await super(players)
	_arena = current_scene.get_node(^"GreyboxArena") as GreyboxArena


func _is(state: BaseEnemy.State, text: String) -> void:
	await _all_show_of("state", state, text)


func _all_show_of(what: String, value: Variant, text: String) -> void:
	await _until(func() -> bool: return _shown.all_show_of(_number, what) == _in_each_game(value))
	_equal(_shown.all_show_of(_number, what), _in_each_game(value), text)


func _is_at(there: Vector3, text: String) -> void:
	await _until(func() -> bool: return _farthest_from(there) < ALIKE_M)
	var off_m: float = _farthest_from(there)
	_equal(off_m < ALIKE_M, true, "%s (%.2f m)" % [text, off_m])


## In the game that shows it farthest from there.
func _farthest_from(there: Vector3) -> float:
	return _shown.all_show_of(_number, "at").map(func(at: Variant) -> float:
		return INF if at == null else (at as Vector3).distance_to(there)).max()


## Every game has played that sound.
func _is_heard(sound: StringName, text: String) -> void:
	var has_all: Callable = func() -> Array:
		return _shown.all_show("enemy_sounds").map(func(played: Dictionary) -> bool: return played.has(sound))
	await _until(func() -> bool: return has_all.call() == _in_each_game(true))
	_equal(has_all.call(), _in_each_game(true), text)


## Until their own game has them there, with their eyes on that place.
func _put_facing(slot: int, there: Vector3, eyes_on: Vector3) -> void:
	_put(slot, there)
	await _until(func() -> bool: return _probe.own_place(slot).distance_to(there) < 0.3)
	_shown.turn_to.rpc_id(_net.peer_at(slot), eyes_on)
	await _wait(0.3)


func _lot(there: Vector3) -> Vector3:
	return (current_scene.get_node(^"Route/Island") as Node3D).to_global(there)
