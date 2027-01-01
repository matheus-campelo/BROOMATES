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
## How far before a nest, for one metre from it to the free floor beside its shelf.
const OUT: float = 2.6
const IN_THE_NEST_M: float = 1.2
const ON_THE_EDGE: Vector3 = Vector3(0.0, 0.6, 0.6)
## A roof that no walker has a way down from.
const ROOF_ROOM: NodePath = ^"Module04AisleB"
const ON_ITS_ROOF: Vector3 = Vector3(-4.5, 5.3, 1.0)
## Higher than this over the parking lot is still up on a roof.
const UP_M: float = 1.0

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


static func roof_spot(route: Route) -> Vector3:
	return (route.island_builder.get_node(ROOF_ROOM) as Node3D).to_global(ON_ITS_ROOF)


static func is_up(route: Route, body: Node3D, over_m: float = UP_M) -> bool:
	return route.island.to_local(body.global_position).y > over_m


func _comes_down(body: Node3D, text: String, over_m: float = UP_M, wait_sec: float = WAIT_SEC) -> void:
	await _until(func() -> bool: return not is_up(_route, body, over_m), wait_sec)
	_equal(is_up(_route, body, over_m), false, text)


## Into their hands, from right before them.
static func hand_over(arena: GreyboxArena, wizard: WizardPlayer, goods: SharedCrate) -> void:
	var hands: CarryHands = CarryHands.of(wizard)
	arena.place(goods, hands.global_transform * Vector3(0.0, 0.6, -1.0), BodySnapshot.Move.LAID_OUT)
	hands.grab_body(goods)


## The free floor beside the shelf that the nest is on.
static func floor_before(nest: Vector3, enemies: EnemySync) -> Vector3:
	var air: FlightPath = enemies.get_node(^"Air") as FlightPath
	return air.floor_by(nest + (air.floor_by(nest) - nest) * Vector3(OUT, 0.0, OUT))


## Their hat and beard, once off, onto that floor. Each flies off its own way, and under a shelf
## no pigeon sees it.
static func lay_down(arena: GreyboxArena, wizard: Node3D, there: Vector3) -> void:
	for slot: StringName in PigeonClaws.SLOTS:
		var piece: DetachedProp = (wizard.get_node(^"WizardCosmetics") as WizardCosmetics).loose_piece(slot)
		if piece != null:
			arena.place(piece, there + Vector3.UP * 0.5, BodySnapshot.Move.LAID_OUT)


## Which of the wizard's hat and beard lie in that nest.
static func stolen_from(wizard: Node3D, nest: Vector3) -> Array[StringName]:
	var worn: WizardCosmetics = wizard.get_node(^"WizardCosmetics") as WizardCosmetics
	return PigeonClaws.SLOTS.filter(func(slot: StringName) -> bool:
		var piece: DetachedProp = worn.loose_piece(slot)
		return piece != null and piece.global_position.distance_to(nest) < IN_THE_NEST_M)


## Up there with the pigeon that sits on it, and facing the piece.
static func climb_to(check: RoomCheck, wizard: WizardPlayer, thief: Pigeon, slot: StringName) -> void:
	var there: Vector3 = thief.post + ON_THE_EDGE
	(check.current_scene.get_node(^"GreyboxArena") as GreyboxArena).place(wizard, there,
			BodySnapshot.Move.LAID_OUT)
	await check._ticks(3)  # until then it is still on the floor it comes from
	await check._until(func() -> bool: return wizard.is_on_floor() and thief.velocity.is_zero_approx())
	var piece: Vector3 = (wizard.get_node(^"WizardCosmetics") as WizardCosmetics).loose_piece(slot).global_position
	there = wizard.global_position
	wizard.facing_yaw = atan2(there.x - piece.x, there.z - piece.z)
	await check._ticks(3)


func _hasten(is_hasty: bool) -> void:
	var haste: int = HASTE if is_hasty else 1
	Engine.time_scale = haste
	Engine.physics_ticks_per_second = 60 * haste
	Engine.max_physics_steps_per_frame = HASTY_STEPS if is_hasty else 8


## In the parking lot, from its middle.
func _lot(there: Vector3) -> Vector3:
	return _route.island.to_global(there)


## For what happens as a frame is drawn, such as a tween's step: a slow computer has several
## physics ticks in one frame, so _ticks may be over before it. The second frame is after the
## steps of the first.
func _frames(count: int) -> void:
	for frame: int in count:
		await process_frame
