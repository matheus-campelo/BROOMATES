@abstract
class_name NightCheck
extends RoomCheck
## Base of the checks of the noises and the enemies: one game, a host with no guests as in
## the training on one PC, that plays on the island of a night.

const ONLINE_PATH: String = "res://scenes/main/online_world.tscn"
## The island of the first night of this room.
const ROOM: int = 7
## Enemies move by the time of the game, so a long way takes less time to wait for, and a
## slow computer gets as many ticks for it as a fast one.
const HASTE: int = 4
const HASTY_STEPS: int = 32

var _noise: NoiseSystemNode
var _game: GameManagerNode
var _arena: GreyboxArena
var _route: Route
var _broom: Broom
var _wizard: WizardPlayer
var _loot: LootSync
var _enemies: EnemySync


func _open_island() -> void:
	var net: NetworkManagerNode = root.get_node(^"NetworkManager") as NetworkManagerNode
	net.start_local_training()
	change_scene_to_file(ONLINE_PATH)
	await _until(func() -> bool: return current_scene != null and net.playing)
	net.world_seed = ROOM
	_noise = root.get_node(^"NoiseSystem") as NoiseSystemNode
	_game = root.get_node(^"GameManager") as GameManagerNode
	_arena = current_scene.get_node(^"GreyboxArena") as GreyboxArena
	_route = current_scene.get_node(^"Route") as Route
	_broom = current_scene.get_node(^"Broom") as Broom
	_wizard = current_scene.get_node(^"WizardPlayer") as WizardPlayer
	_loot = current_scene.get_node(^"LootSync") as LootSync
	_enemies = current_scene.get_node(^"EnemySync") as EnemySync


func _close_island(suite: String) -> void:
	(root.get_node(^"NetworkManager") as NetworkManagerNode).leave_room()
	await _ticks(3)
	_finish(suite)


## What is loose on the island stays there once the broom is moored at it.
func _moor_at_the_island() -> void:
	_arena.place_body(_broom, _broom.global_position + Vector3(0.0, 9.0, -49.0))
	_broom.break_anchor()
	await _until(func() -> bool: return _game.phase == GameManagerNode.EXPEDITION)
	_arena.place_body(_broom, _route.island.global_position + Vector3(0.0, 0.7, 0.0))
	_broom.engage_anchor()


## Into the wizard's hands, from right before them.
func _hand_over(goods: SharedCrate) -> void:
	var hands: CarryHands = CarryHands.of(_wizard)
	_arena.place_body(goods, hands.global_transform * Vector3(0.0, 0.6, -1.0))
	hands.grab_body(goods)


func _hasten(is_hasty: bool) -> void:
	var haste: int = HASTE if is_hasty else 1
	Engine.time_scale = haste
	Engine.physics_ticks_per_second = 60 * haste
	Engine.max_physics_steps_per_frame = HASTY_STEPS if is_hasty else 8


## In the parking lot, from its middle.
func _lot(there: Vector3) -> Vector3:
	return _route.island.to_global(there)
