class_name TrainingCrossingPhase
extends RefCounted
## The part of local_training_check about the way to the island: the winch takes a chest off
## its balloon, for one alone on the broom and for one of two, and it is loot like any other.
## Intent: issue #80 (the training on one PC can be played from start to end, by one and by
## two players) and docs/GDD.md 4.3 ("baús em balões pescáveis com guincho").

## Inside of the reach of the winch.
const NEAR_M: float = 6.0
const ABOARD_M: float = 2.0
## At home, where the Guild buys what is brought.
const YARD: Vector3 = Vector3(2.5, 0.5, 0.0)

var _check: RoomCheck
var _world: Node
var _broom: Broom
var _sync: BroomSync
var _arena: GreyboxArena


func _init(check: RoomCheck) -> void:
	_check = check
	_world = check.current_scene
	_broom = _world.get_node(^"Broom") as Broom
	_sync = _world.get_node(^"BroomSync") as BroomSync
	_arena = _world.get_node(^"GreyboxArena") as GreyboxArena


## That wizard has the winch: alone on the broom, or behind in it. The chest ends up at home,
## and the broom is moored on its pad again.
func fish(wizard: WizardPlayer, who: String) -> LootItem:
	var pad: Vector3 = _broom.global_position
	var is_alone: bool = _broom.get_crew().count() == 0
	if is_alone:
		_sync.act_for(wizard, SeatController.Act.BOARD, Vector3.FORWARD)
		await _check._until(func() -> bool: return _broom.get_crew().seat_of(wizard) >= 0)
	var chest: LootItem = _still_chest()
	var spot: Vector3 = chest.global_position
	RoomCheck.press_key(KEY_CTRL, true)
	_arena.place(_broom, spot + Vector3(0.0, 0.0, NEAR_M), GreyboxArena.Move.LAID_OUT)
	_broom.break_anchor()
	# The wizard goes along a moment later, and aims from where the eyes are.
	await _check._until(func() -> bool: return (not SeatController.of(wizard).is_sliding()
			and wizard.global_position.distance_to(_broom.global_position) < ABOARD_M))
	RoomCheck.look_from(wizard, chest.global_position)
	await _check._until(_broom.get_winch().get_sight().has_target)
	RoomCheck.press_mouse(MOUSE_BUTTON_LEFT, true)
	await _check._until(func() -> bool: return _broom.get_winch().get_load() == chest)
	RoomCheck.press_mouse(MOUSE_BUTTON_LEFT, false)
	var balloon: Node3D = chest.find_child("Use", true, false) as Node3D
	await _check._until(func() -> bool: return not balloon.is_visible_in_tree())
	_check._equal([_broom.get_winch().get_load(), balloon.is_visible_in_tree()], [chest, false],
			"%s takes a chest off its balloon with the winch" % who)
	RoomCheck.press_key(KEY_CTRL, false)
	_arena.place(_broom, pad, GreyboxArena.Move.LAID_OUT)
	_broom.engage_anchor()
	_arena.place(chest, (_world.get_node(^"HubIsland") as Node3D).global_position + YARD,
			GreyboxArena.Move.LAID_OUT)
	if is_alone:
		_sync.act_for(wizard, SeatController.Act.LEAVE, Vector3.FORWARD)
		await _check._until(func() -> bool: return _broom.get_crew().seat_of(wizard) < 0)
	return chest


## Out of every wind, so that the broom waits beside it.
func _still_chest() -> LootItem:
	var gusts: Array[Node] = _world.get_node(^"Crossing").find_children("*", "Gust", false, false)
	return _check.get_nodes_in_group(SkyChests.GROUP).filter(func(chest: Node3D) -> bool:
		return gusts.all(func(gust: Gust) -> bool:
			return chest.global_position.distance_to(gust.global_position) > gust.data.gust_reach_m))[0]
