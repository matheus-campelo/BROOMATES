@abstract
class_name TrainingGamesCheck
extends MenuCheck
## Base of the check of "Treino no mesmo PC": into it from the menu, to the island and back,
## and what a room of the market has to give, and its traps and puzzles do, to whichever of
## the two wizards is in it.

const ONLINE_PATH: String = "res://scenes/main/online_world.tscn"
const MENU_PATH: String = "res://scenes/main/main_menu.tscn"
## The rooms of the market where P1 and then P2 play: M3.2 and all that M3.3 finished.
const M3_3_ROOMS: Array[StringName] = [&"Module06ColdStorage", &"Module07Stockroom",
		&"Module08Checkouts", &"Module09ManagerOffice", &"Module10LoadingDock"]
const P1_ROOMS: Array[StringName] = [&"Module02Entrance"] + M3_3_ROOMS
const P2_ROOMS: Array[StringName] = [&"Module05AisleC"] + M3_3_ROOMS
const TRAP_MOVES_M: float = 2.0
const BY_THE_ALTAR_M: float = 2.0

var _net: NetworkManagerNode
var _game: GameManagerNode
var _economy: EconomyManagerNode
var _arena: GreyboxArena
var _crew: WizardCrew
var _broom: Broom
var _broom_sync: BroomSync
var _crate_sync: CrateSync
var _rescue: RescueSync
var _expedition: Expedition
var _route: Route
var _hub: Haven
var _book: Grimoire
var _loot: LootSync
var _local: LocalTraining
var _p1: WizardPlayer
var _sign: FlightSign


func _enter_training_from_menu() -> void:
	_push_pad(JOY_BUTTON_DPAD_DOWN)
	_push_pad(JOY_BUTTON_DPAD_DOWN)
	_push_pad(JOY_BUTTON_A)
	await _until(func() -> bool:
		return current_scene != null and current_scene.scene_file_path == ONLINE_PATH)
	await _wait(0.2)
	_arena = current_scene.get_node(^"GreyboxArena") as GreyboxArena
	_crew = current_scene.get_node(^"WizardCrew") as WizardCrew
	_broom = current_scene.get_node(^"Broom") as Broom
	_broom_sync = current_scene.get_node(^"BroomSync") as BroomSync
	_crate_sync = current_scene.get_node(^"CrateSync") as CrateSync
	_rescue = current_scene.get_node(^"RescueSync") as RescueSync
	_expedition = current_scene.get_node(^"Expedition") as Expedition
	_route = current_scene.get_node(^"Route") as Route
	_hub = current_scene.get_node(^"HubIsland") as Haven
	_book = current_scene.get_node(^"Crates/Grimoire") as Grimoire
	_loot = current_scene.get_node(^"LootSync") as LootSync
	_local = current_scene.get_node(^"LocalTraining") as LocalTraining
	_p1 = current_scene.get_node(^"WizardPlayer") as WizardPlayer
	_sign = current_scene.get_node(^"FlightSign") as FlightSign
	_equal([_net.local_training, _net.state, _net.playing], [true, NetworkManagerNode.HOSTING, true],
			"local training enters online_world as offline host")
	_equal([_local.visible, _broom.allow_solo_flights, _expedition.is_free_training()],
			[true, true, false], "LocalTraining is active and solo expedition is enabled")


func _moor_at_the_island() -> void:
	_arena.place_body(_broom, _hub.global_position + Vector3(0.0, 9.0, -49.0))
	_broom.break_anchor()
	await _until(func() -> bool: return _game.phase == GameManagerNode.EXPEDITION)
	_arena.place_body(_broom, _route.island.global_position + Vector3(0.0, 0.7, 0.0))
	_broom.engage_anchor()


func _moor_at_home() -> void:
	_arena.place_body(_broom, _hub.points.global_position + Vector3(0.0, 0.7, -2.7))
	_broom.engage_anchor()
	await _until(func() -> bool: return _game.phase == GameManagerNode.SETTLEMENT)


## The altar teaches, the loot is taken and the high place of a nest holds whoever lands.
func _a_room_works_for(wizard: WizardPlayer, who: String, room: StringName) -> void:
	var inside: Node3D = _route.get_node("GeneratedModules/" + room) as Node3D
	var where: String = "%s in %s" % [who, room]
	await _copy_from(wizard, _first(inside, SpellAltar.GROUP), where)
	var spot: Vector3 = _first(inside, LootSync.SPOTS).global_position
	var piece: LootItem = _loot.loot[0]
	_arena.place_body(piece, spot)
	_place(wizard, spot.move_toward(inside.global_position + Vector3.UP * spot.y, 1.0))
	await _ticks(3)
	_crate_sync.hands_for(wizard, PlayerHands.Act.GRAB, _crate_sync.index_of(piece), Vector3.FORWARD, 0.0)
	_equal(CarryHands.of(wizard).get_held_body(), piece, "%s takes the loot of its place" % where)
	CarryHands.of(wizard).force_drop()
	var nest: Vector3 = _first(inside, &"nest_spots").global_position
	_place(wizard, nest + Vector3.UP)
	await _ticks(3)  # until then it is still on the floor it was taken from
	await _until(wizard.is_on_floor)
	_equal(absf(wizard.global_position.y - nest.y) < 0.2, true,
			"%s stands on what is under the nest: %.2v, %.2v" % [where, wizard.global_position, nest])


## The mine throws, the conveyor carries and the fan blows each wizard of this computer.
func _the_traps_work_for(wizard: WizardPlayer, who: String) -> void:
	var mine: Node3D = get_nodes_in_group(&"mines")[0]
	_place(wizard, mine.global_position + Vector3.UP)
	await _until(wizard.is_tumbled)
	_equal(wizard.is_tumbled(), true, "%s falls over on a mine" % who)
	await _until(func() -> bool: return not wizard.is_tumbled())
	await _is_moved_by(get_nodes_in_group(&"conveyors")[0], wizard, Vector3(0.0, 0.4, 1.3), who)
	await _is_moved_by(get_nodes_in_group(&"fans")[0], wizard, Vector3(0.0, 0.05, -1.4), who)


## With a friend for the other plate and the other end, or alone with a crate for them.
func _the_puzzles_work_for(wizard: WizardPlayer, who: String, friend: WizardPlayer = null) -> void:
	var door: WeightPlateDoor = current_scene.get_node(^"PuzzleSync/WeightPlateDoor") as WeightPlateDoor
	var seesaw: Node3D = current_scene.get_node(^"PuzzleSync/LaunchSeesaw") as Node3D
	var crate: SharedCrate = current_scene.get_node(^"Crates/PadCrate") as SharedCrate
	_place(wizard, door.global_transform * Vector3(-0.95, 0.15, -1.95))
	if friend != null:
		_place(friend, door.global_transform * Vector3(0.95, 0.15, -1.95))
	else:
		_arena.place_body(crate, door.global_transform * Vector3(0.95, 0.6, -1.95))
	await _until(door.is_open)
	_equal(door.is_open(), true, "%s opens the door of the plates" % who)
	if friend != null:
		_place(wizard, seesaw.global_transform * Vector3(0.0, 0.6, 1.3))
		await _ticks(3)
		await _until(wizard.is_on_floor)
		_place(friend, seesaw.global_transform * Vector3(0.0, 1.7, -1.4))
	else:
		await _throw_onto(seesaw, wizard, crate)
	await _until(wizard.is_tumbled)
	await _until(func() -> bool: return not wizard.is_tumbled())
	var altar: Node3D = current_scene.get_node(^"PuzzleSync/HighAltar") as Node3D
	var off_m: float = wizard.global_position.distance_to(altar.global_position)
	_equal(off_m < BY_THE_ALTAR_M, true, "the seesaw throws %s to the high altar (%.1f m from it)" % [who, off_m])


## Walks onto the low end with it, and throws it over to the high one.
func _throw_onto(seesaw: Node3D, wizard: WizardPlayer, crate: SharedCrate) -> void:
	_place(wizard, seesaw.global_transform * Vector3(0.0, 0.05, 2.6))
	_arena.place_body(crate, seesaw.global_transform * Vector3(0.0, 0.6, 3.6))
	await _ticks(3)
	_crate_sync.hands_for(wizard, PlayerHands.Act.GRAB, _crate_sync.index_of(crate), Vector3.FORWARD, 0.0)
	press_key(KEY_W, true)
	await _until(func() -> bool: return seesaw.to_local(wizard.global_position).z < 1.6)
	press_key(KEY_W, false)
	await _wait(0.3)
	_crate_sync.hands_for(wizard, PlayerHands.Act.THROW, -1, -seesaw.global_basis.z, 0.5)


func _is_moved_by(trap: Node3D, wizard: WizardPlayer, there: Vector3, who: String) -> void:
	_place(wizard, trap.global_transform * there)
	var is_moved: Callable = func() -> bool:
		return trap.to_local(wizard.global_position).z < there.z - TRAP_MOVES_M
	await _until(is_moved, IndustrialFan.CYCLE_S * 2.0)
	_equal(is_moved.call(), true, "%s stands still and is moved by the %s" % [who, trap.name])


func _copy_from(wizard: WizardPlayer, altar: Node3D, where: String) -> void:
	var copied: int = _book.get_pages().size()
	_arena.place_body(_book, altar.global_transform * Vector3(0.0, 0.4, 1.8))
	_place(wizard, altar.global_transform * Vector3(0.0, 0.1, 1.8))
	await _ticks(3)
	_crate_sync.hands_for(wizard, PlayerHands.Act.GRAB, _crate_sync.index_of(_book), Vector3.FORWARD, 0.0)
	await _until(func() -> bool: return _book.get_pages().size() > copied, 10.0)
	_equal(_book.get_pages().size(), copied + 1, "%s copies a spell from the altar" % where)
	CarryHands.of(wizard).force_drop()


func _first(place: Node, group: StringName) -> Node3D:
	return get_nodes_in_group(group).filter(place.is_ancestor_of)[0] as Node3D


func _place(wizard: WizardPlayer, there: Vector3) -> void:
	_arena.place_wizard(wizard, there)


func _tap_key(key: Key) -> void:
	press_key(key, true)
	await _wait(0.1)
	press_key(key, false)
	await _wait(0.1)


func _tap_pad(button: JoyButton) -> void:
	press_pad(button, true)
	await _wait(0.1)
	press_pad(button, false)
	await _wait(0.1)


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout
