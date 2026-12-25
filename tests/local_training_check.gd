extends MenuCheck
## End-to-end check for "Treino no mesmo PC" (1P solo & 2P local) in online_world.tscn.
## Intent: blueprint #104 section 1(f) — menu -> online_world offline host, VOO 1/2/3
## solo (K/Back), solo expedition E2E (island/storm/altar+grimoire/loot/return/sale/
## StarMap/Wardrobe/BroomShop), 2P local toggle (board/fly/1-key swap/basket/abyss rescue/
## despawn without leaks) and clean return to main_menu.
## Run: godot --headless --path . --script res://tests/local_training_check.gd

const ONLINE_PATH: String = "res://scenes/main/online_world.tscn"
const MENU_PATH: String = "res://scenes/main/main_menu.tscn"
const IN_THE_PIT: Vector3 = Vector3(14.0, -1.2, 16.2)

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
var _local: LocalTraining
var _p1: WizardPlayer
var _sign: FlightSign


func _run() -> void:
	_net = root.get_node(^"NetworkManager") as NetworkManagerNode
	_game = root.get_node(^"GameManager") as GameManagerNode
	_economy = root.get_node(^"EconomyManager") as EconomyManagerNode
	change_scene_to_file(MENU_PATH)
	await _until_menu()
	await _enter_training_from_menu()
	await _solo_flight_modes()
	await _solo_expedition_cycle()
	await _hub_terminals_work()
	await _local_duo_cycle()
	await _return_to_menu()
	_finish("LOCAL TRAINING")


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
	_local = current_scene.get_node(^"LocalTraining") as LocalTraining
	_p1 = current_scene.get_node(^"WizardPlayer") as WizardPlayer
	_sign = current_scene.get_node(^"FlightSign") as FlightSign
	_equal([_net.local_training, _net.state, _net.playing], [true, NetworkManagerNode.HOSTING, true],
			"local training enters online_world as offline host")
	_equal([_local.visible, _broom.allow_solo_flights, _expedition.is_free_training()],
			[true, true, false], "LocalTraining is active and solo expedition is enabled")


func _solo_flight_modes() -> void:
	var title: Label3D = _sign.get_node(^"Board/TitleLabel") as Label3D
	var hint: Label3D = _sign.get_node(^"Board/HintLabel") as Label3D
	_place(_p1, _broom.global_position + Vector3(0.0, 0.1, 1.4))
	await _wait(0.1)
	_broom_sync.act_for(_p1, SeatController.Act.BOARD, Vector3.FORWARD)
	await _until(func() -> bool:
		return _broom.get_crew().seat_of(_p1) == 0 and not SeatController.of(_p1).is_sliding())
	await _ticks(3)
	_equal([title.text, hint.text], ["VOO 1", FlightSign.HINT],
			"solo VOO 1 shows the mode-switch hint")
	await _tap_key(KEY_K)
	await _until(func() -> bool: return _broom.flight == BroomData.Flight.DIAGONAL)
	_equal([_broom.flight, title.text], [BroomData.Flight.DIAGONAL, "VOO 2"],
			"K switches solo broom to VOO 2")
	await _ticks(3)
	await _tap_pad(JOY_BUTTON_BACK)
	await _until(func() -> bool: return _broom.flight == BroomData.Flight.SPLIT)
	_equal([_broom.flight, title.text], [BroomData.Flight.SPLIT, "VOO 3"],
			"gamepad Back switches solo broom to VOO 3")
	await _ticks(3)
	await _tap_key(KEY_K)
	await _until(func() -> bool: return _broom.flight == BroomData.Flight.CLASSIC)
	_equal([_broom.flight, title.text], [BroomData.Flight.CLASSIC, "VOO 1"],
			"cycles back to VOO 1")
	await _until(func() -> bool: return not SeatController.of(_p1).is_sliding())
	_broom_sync.act_for(_p1, SeatController.Act.LEAVE, Vector3.FORWARD)
	await _until(func() -> bool: return _broom.get_crew().seat_of(_p1) < 0)


func _solo_expedition_cycle() -> void:
	var hub: Haven = current_scene.get_node(^"HubIsland") as Haven
	var storm_seen: Array[bool] = [false]
	var conn: Callable = func(_s: float) -> void: storm_seen[0] = true
	_game.storm_timer_updated.connect(conn)
	_arena.place_body(_broom, hub.global_position + Vector3(0.0, 9.0, -49.0))
	_broom.break_anchor()
	await _until(func() -> bool: return _game.phase == GameManagerNode.EXPEDITION)
	var island_pad: Vector3 = _route.island.global_position + Vector3(0.0, 0.7, 0.0)
	_arena.place_body(_broom, island_pad)
	_broom.engage_anchor()
	await _until(func() -> bool: return storm_seen[0])
	_equal([_game.phase, storm_seen[0]], [GameManagerNode.EXPEDITION, true],
			"solo mooring on the island starts expedition and Arcane Storm")
	_game.storm_timer_updated.disconnect(conn)
	var book: Grimoire = current_scene.get_node(^"Crates/Grimoire") as Grimoire
	var altars: Array[Node] = get_nodes_in_group(SpellAltar.GROUP)
	var altar: SpellAltar = altars[1] as SpellAltar
	_arena.place_body(book, altar.global_position + Vector3(0.0, 0.4, 1.8))
	_place(_p1, altar.global_position + Vector3(0.0, 0.1, 1.8))
	await _ticks(3)
	_crate_sync.hands_for(_p1, PlayerHands.Act.GRAB, _crate_sync.index_of(book), Vector3.FORWARD, 0.0)
	await _until(func() -> bool: return book.get_pages().size() >= 1, 10.0)
	_equal(book.get_pages().size() >= 1, true, "grimoire copies a spell from an altar")
	CarryHands.of(_p1).force_drop()
	var loot_sync: LootSync = current_scene.get_node(^"LootSync") as LootSync
	var loot_item: LootItem = loot_sync.loot[0]
	_arena.place_body(book, hub.global_position + Vector3(1.0, 0.5, 0.0))
	_arena.place_body(loot_item, hub.global_position + Vector3(-1.0, 0.5, 0.0))
	var hub_pad: Vector3 = hub.points.global_position + Vector3(0.0, 0.7, -2.7)
	_arena.place_body(_broom, hub_pad)
	_broom.engage_anchor()
	await _until(func() -> bool: return _game.phase == GameManagerNode.SETTLEMENT)
	_equal(_game.phase, GameManagerNode.SETTLEMENT, "returning solo to hub opens SETTLEMENT")
	var counter: SaleCounter = current_scene.get_node(^"HubIsland/Office/SaleCounter") as SaleCounter
	var before_coins: int = _economy.balance
	_place(_p1, counter.sale_point.global_position + Vector3(0.0, -0.8, -0.9))
	await _wait(0.2)
	await _tap_key(KEY_E)
	await _wait(0.15)
	await _tap_key(KEY_E)
	await _until(func() -> bool: return _game.phase == GameManagerNode.PREPARATION)
	_equal([_economy.balance > before_coins, _game.night], [true, 2],
			"closing the sale solo pays coins and advances night")


func _hub_terminals_work() -> void:
	var star_map: StarMap = current_scene.get_node(^"HubIsland/Office/StarMap") as StarMap
	var route_choice: RouteChoice = current_scene.get_node(^"RouteChoice") as RouteChoice
	var old_picked: int = route_choice._picked
	_place(_p1, star_map.point.global_position + Vector3(0.0, -0.8, -0.9))
	await _wait(0.1)
	star_map.point.used.emit(_p1)
	await _wait(0.1)
	_equal(route_choice._picked != old_picked, true, "StarMap cycles route offline")
	var stands: Array[Node] = get_nodes_in_group(BroomStand.GROUP)
	var cos_stands: Array[Node] = get_nodes_in_group(CosmeticStand.GROUP)
	_equal([stands.size() >= 1, cos_stands.size() >= 1], [true, true],
			"BroomShop and Wardrobe stands are present in local training")


func _local_duo_cycle() -> void:
	var orphans_before: int = Node.get_orphan_node_ids().size()
	var reach: Interactable = _local.get_node(^"Reach") as Interactable
	_place(_p1, reach.global_position + Vector3(0.0, -0.8, 0.7))
	await _wait(0.1)
	await _tap_key(KEY_E)
	await _until(func() -> bool: return _local.is_partner_active())
	var p2: WizardPlayer = _local.get_partner()
	if p2 == null:
		_equal(false, true, "P2 spawned via E at LocalTraining")
		return
	var p2_cam: Camera3D = p2.get_node(^"CameraRig/SpringArm3D/Camera3D") as Camera3D
	var p2_label: Label3D = p2.get_node(^"NameLabel") as Label3D
	_equal([p2.local_player_index, p2.owns_presentation, p2_cam.current, p2_label.text],
			[1, false, false, "Aprendiz 2"], "P2 spawned with secondary input and no camera takeover")
	_equal([_crew.wizard_at(1), _crew.slot_of(p2)], [p2, 1], "WizardCrew maps P2 to slot 1")
	_place(_p1, _broom.global_position + Vector3(-1.0, 0.1, 0.8))
	_place(p2, _broom.global_position + Vector3(1.0, 0.1, 0.8))
	await _until(func() -> bool: return _broom.group_size == 2)
	_broom_sync.act_for(_p1, SeatController.Act.BOARD, Vector3.FORWARD)
	_broom_sync.act_for(p2, SeatController.Act.BOARD, Vector3.FORWARD)
	await _until(func() -> bool: return _broom.get_crew().count() == 2)
	var p1_before: int = _broom.get_crew().seat_of(_p1)
	var p2_before: int = _broom.get_crew().seat_of(p2)
	_broom_sync.act_for(_p1, SeatController.Act.SWAP, Vector3.FORWARD)
	await _until(func() -> bool:
		return _broom.get_crew().seat_of(_p1) == p2_before and _broom.get_crew().seat_of(p2) == p1_before)
	_equal([_broom.get_crew().seat_of(_p1), _broom.get_crew().seat_of(p2)],
			[p2_before, p1_before], "1-key SWAP exchanges P1 and P2 seats directly")
	await _until(func() -> bool:
		return not SeatController.of(_p1).is_sliding() and not SeatController.of(p2).is_sliding())
	_broom_sync.act_for(_p1, SeatController.Act.LEAVE, Vector3.FORWARD)
	_broom_sync.act_for(p2, SeatController.Act.LEAVE, Vector3.FORWARD)
	await _until(func() -> bool: return _broom.get_crew().count() == 0)
	var crate: SharedCrate = current_scene.get_node(^"Crates/PadCrate") as SharedCrate
	_arena.place_body(crate, CarryHands.of(p2).global_transform * Vector3(0.0, 0.6, -1.0))
	await _ticks(3)
	_crate_sync.hands_for(p2, PlayerHands.Act.GRAB, _crate_sync.index_of(crate), Vector3.FORWARD, 0.0)
	_equal(CarryHands.of(p2).get_held_body(), crate, "P2 grabs crate through CrateSync.hands_for")
	CarryHands.of(p2).put_down()
	_place(p2, IN_THE_PIT)
	await _until(func() -> bool: return _rescue.fall_of(1) == RescueSync.Fall.GLIDING)
	await _ticks(1)
	_equal([_rescue.fall_of(1), p2.air.is_gliding], [RescueSync.Fall.GLIDING, true],
			"RescueSync glides P2 without RemoteWizard cast crash")
	await _until(func() -> bool: return _broom.get_crew().seat_of(p2) >= 0, RescueSync.RESCUE_SEC + 3.0)
	_equal(_broom.get_crew().seat_of(p2) >= 0, true, "P2 is rescued back aboard the broom")
	_broom_sync.act_for(p2, SeatController.Act.LEAVE, Vector3.FORWARD)
	await _until(func() -> bool: return _broom.get_crew().seat_of(p2) < 0)
	_place(_p1, reach.global_position + Vector3(0.0, -0.8, 0.7))
	await _ticks(3)
	await _tap_pad(JOY_BUTTON_X)
	await _until(func() -> bool: return not _local.is_partner_active())
	await _until(func() -> bool: return _broom.group_size == 1)
	await _wait(0.2)
	_equal([_crew.wizard_at(1), _broom.group_size, Node.get_orphan_node_ids().size() - orphans_before],
			[null, 1, 0], "despawning P2 via gamepad X returns to 1P with zero leaks")


func _return_to_menu() -> void:
	_net.leave_room()
	await _until_menu()
	_equal([_net.local_training, _net.state, current_scene.scene_file_path],
			[false, NetworkManagerNode.OFFLINE, MENU_PATH], "leaving training returns cleanly to menu")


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
