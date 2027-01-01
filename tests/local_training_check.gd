extends TrainingGamesCheck # seconds: 114 # green: ^LOCAL TRAINING SUMMARY: [1-9][0-9]* passed, 0 failed
## End-to-end check for "Treino no mesmo PC" (1P solo & 2P local) in online_world.tscn.
## Intent: blueprint #104 section 1(f) — menu -> online_world offline host, VOO 1/2/3
## solo (K/Back), solo expedition E2E (island/storm/altar+grimoire/loot/return/sale/
## StarMap/Wardrobe/BroomShop), 2P local toggle (board/fly/1-key swap/basket/abyss rescue/
## despawn without leaks) and clean return to main_menu. And docs/PROGRESS.md, alone and by two:
## what the market gains (M3, TrainingEnemiesPhase), the way there (TrainingCrossingPhase) and
## the Star Map, the radio and the economy log (TrainingNightPhase).
## Run: godot --headless --path . --script res://tests/local_training_check.gd

const IN_THE_PIT: Vector3 = Vector3(14.0, -1.2, 16.2)
const CLIMB_M: float = 6.0
const VIEW_REACH_M: float = 8.0
const RISKY: Array[StringName] = [&"fragile_loot", &"blackout"]

var _enemies: TrainingEnemiesPhase
var _night: TrainingNightPhase


func _run() -> void:
	_net = root.get_node(^"NetworkManager") as NetworkManagerNode
	_game = root.get_node(^"GameManager") as GameManagerNode
	_economy = root.get_node(^"EconomyManager") as EconomyManagerNode
	change_scene_to_file(MENU_PATH)
	await _until_menu()
	await _enter_training_from_menu()
	_night = TrainingNightPhase.new(self)
	await _solo_flight_modes()
	await _solo_expedition_cycle()
	await _hub_terminals_work()
	await _local_duo_cycle()
	await _return_to_menu()
	_finish("LOCAL TRAINING")


func _solo_flight_modes() -> void:
	var title: Label3D = _sign.get_node(^"Board/TitleLabel") as Label3D
	var hint: Label3D = _sign.get_node(^"Board/HintLabel") as Label3D
	_place(_p1, _broom.global_position + Vector3(0.0, 0.1, 1.4))
	await _wait(0.1)
	_broom_sync.act_for(_p1, SeatController.Act.BOARD, Vector3.FORWARD)
	await _until(func() -> bool:
		return _broom.get_crew().seat_of(_p1) == 0 and not SeatController.of(_p1).is_sliding())
	await _ticks(3)
	_equal([title.text, hint.text], ["VOO 1", "[Back] a bordo troca o voo"],
			"issue 100: the sign names Back after entering training on the gamepad")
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
	var storm_seen: Array[bool] = [false]
	var conn: Callable = func(_s: float) -> void: storm_seen[0] = true
	_game.storm_timer_updated.connect(conn)
	var chest: LootItem = await TrainingCrossingPhase.new(self).fish(_p1, "P1 alone")
	await _moor_at_the_island()
	await _until(func() -> bool: return storm_seen[0])
	_equal([_game.phase, storm_seen[0]], [GameManagerNode.EXPEDITION, true],
			"solo mooring on the island starts expedition and Arcane Storm")
	_game.storm_timer_updated.disconnect(conn)
	var altar: SpellAltar = _first(_route.island, SpellAltar.GROUP) as SpellAltar
	_enemies = TrainingEnemiesPhase.new(self)
	await _enemies.stamps(_p1, "P1, alone,")
	await _enemies.the_mannequin_grabs(_p1)
	_enemies.waits_near(altar)
	await _copy_from(_p1, altar, "P1 at the parking lot")
	await _enemies.comes_to(altar)
	for room: StringName in P1_ROOMS:
		await _a_room_works_for(_p1, "P1", room)
	await _cold_storage_is_dark_and_silent()
	await _the_traps_work_for(_p1, "P1")
	await _the_puzzles_work_for(_p1, "P1 alone")
	await _the_route_works_for([_p1], "P1 alone has")
	await _enemies.the_shadow_catches(_p1, "P1")
	var loot_item: LootItem = _loot.loot[0]
	_arena.place(_book, _hub.global_position + Vector3(1.0, 0.5, 0.0), BodySnapshot.Move.LAID_OUT)
	_arena.place(loot_item, _hub.global_position + Vector3(-1.0, 0.5, 0.0), BodySnapshot.Move.LAID_OUT)
	await _moor_at_home()
	_equal(_game.phase, GameManagerNode.SETTLEMENT, "returning solo to hub opens SETTLEMENT")
	var counter: SaleCounter = current_scene.get_node(^"HubIsland/Office/SaleCounter") as SaleCounter
	var paid: int = (_economy.balance + _economy.sale_value(_book.get_pages())
			+ loot_item.worth() + chest.data.base_value)
	_place(_p1, counter.sale_point.global_position + Vector3(0.0, -0.8, -0.9))
	await _wait(0.2)
	await _tap_key(KEY_E)
	await _wait(0.15)
	await _tap_key(KEY_E)
	await _until(func() -> bool: return _game.phase == GameManagerNode.PREPARATION)
	_equal([_economy.balance, _game.night], [paid, 2],
			"closing the sale solo pays for the book, the loot and the chest and advances night")
	_night.is_not_logged()
	_enemies.is_gone()


## docs/ART_DIRECTION.md section 3, for whoever looks from inside, and only there.
func _cold_storage_is_dark_and_silent() -> void:
	var sun: Node3D = current_scene.get_node(^"Sun") as Node3D
	var music: AudioStreamPlayer = root.get_node(^"AudioManager/AudioMix/MusicLoop") as AudioStreamPlayer
	for room: StringName in [&"Module06ColdStorage", &"Module02Entrance"]:
		var is_cold: bool = room == &"Module06ColdStorage"
		_place(_p1, (_route.get_node("GeneratedModules/" + room) as Node3D).global_position)
		await _until(func() -> bool: return sun.visible != is_cold and (music.volume_db < -80.0) == is_cold)
		_equal([sun.visible, music.volume_db < -80.0], [not is_cold, is_cold], "sun and silence in %s" % room)


## A blackout with fragile loot, and then a night like any other again.
func _the_route_works_for(wizards: Array[WizardPlayer], who: String) -> void:
	var lanterns: Callable = func() -> Array:
		return wizards.map(func(wizard: WizardPlayer) -> int:
			return wizard.find_children("LentLantern", "", true, false).size())
	var choice: RouteChoice = current_scene.get_node(^"RouteChoice") as RouteChoice
	var piece: LootItem = _loot.loot[0]
	var usual: int = piece.worth()
	_routes.wake()
	NightRoutes.pick(choice, _game.cycle, RISKY)
	await _ticks(3)
	_equal([lanterns.call(), piece.worth() > usual], [wizards.map(func(_wizard: WizardPlayer) -> int: return 1), true],
			"%s a lantern in a blackout, and dearer loot" % who)
	_night.is_on_the_radio(RISKY, who)
	_routes.calm()
	NightRoutes.pick(choice, _game.cycle, RISKY)
	await _ticks(3)
	_equal([lanterns.call(), piece.worth()], [wizards.map(func(_wizard: WizardPlayer) -> int: return 0), usual],
			"%s none on any other night" % who)


func _hub_terminals_work() -> void:
	await _night.wears_a_cone(_p1)
	await _night.picks_the_daily(_p1)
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
	_view_is_on_p1("on foot as P2 joins")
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
	await _fly_up_and_back()
	await TrainingCrossingPhase.new(self).fish(_p1, "P1, behind P2,")
	_broom_sync.act_for(_p1, SeatController.Act.LEAVE, Vector3.FORWARD)
	_broom_sync.act_for(p2, SeatController.Act.LEAVE, Vector3.FORWARD)
	await _until(func() -> bool: return _broom.get_crew().count() == 0)
	var crate: SharedCrate = current_scene.get_node(^"Crates/PadCrate") as SharedCrate
	_arena.place(crate, CarryHands.of(p2).global_transform * Vector3(0.0, 0.6, -1.0),
			BodySnapshot.Move.LAID_OUT)
	await _ticks(3)
	_crate_sync.hands_for(p2, PlayerHands.Act.GRAB, _crate_sync.index_of(crate), Vector3.FORWARD, 0.0)
	_equal(CarryHands.of(p2).get_held_body(), crate, "P2 grabs crate through CrateSync.hands_for")
	CarryHands.of(p2).put_down()
	await _moor_at_the_island()
	await _enemies.the_mannequin_is_held_by(p2, _p1)
	for room: StringName in P2_ROOMS:
		await _a_room_works_for(p2, "P2", room)
	await _the_traps_work_for(p2, "P2")
	await _the_puzzles_work_for(p2, "P2 with P1", _p1)
	await _enemies.stamps(p2, "P2")
	await _enemies.steal_from(p2)
	await _the_route_works_for([_p1, p2], "P1 and P2 have")
	await _enemies.the_shadow_catches(p2, "P2")
	await _moor_at_home()
	_place(p2, IN_THE_PIT)
	await _until(func() -> bool: return _rescue.fall_of(1) == RescueSync.Fall.GLIDING)
	await _ticks(1)
	_equal([_rescue.fall_of(1), p2.air.is_gliding], [RescueSync.Fall.GLIDING, true],
			"RescueSync glides P2 without RemoteWizard cast crash")
	await _until(func() -> bool: return _broom.get_crew().seat_of(p2) >= 0, RescueSync.RESCUE_SEC + 3.0)
	_equal(_broom.get_crew().seat_of(p2) >= 0, true, "P2 is rescued back aboard the broom")
	_broom_sync.act_for(p2, SeatController.Act.LEAVE, Vector3.FORWARD)
	await _until(func() -> bool: return _broom.get_crew().seat_of(p2) < 0)
	await _enemies.play_with_two(_p1, p2)
	_place(_p1, reach.global_position + Vector3(0.0, -0.8, 0.7))
	await _ticks(3)
	await _tap_pad(JOY_BUTTON_X)
	await _until(func() -> bool: return not _local.is_partner_active())
	await _until(func() -> bool: return _broom.group_size == 1)
	await _wait(0.2)
	_equal([_crew.wizard_at(1), _broom.group_size, Node.get_orphan_node_ids().size() - orphans_before],
			[null, 1, 0], "despawning P2 via gamepad X returns to 1P with zero leaks")


## By the keys, as the pair would: after the swap, P1 is the one who lifts the broom.
func _fly_up_and_back() -> void:
	var pad: Vector3 = _broom.global_position
	press_key(KEY_W, true)
	await _until(func() -> bool: return _broom.global_position.y > pad.y + CLIMB_M)
	press_key(KEY_W, false)
	_equal(_broom.global_position.y > pad.y + CLIMB_M, true, "the pair lifts the broom by the keys")
	_view_is_on_p1("in flight with P2")
	_arena.place(_broom, pad, BodySnapshot.Move.LAID_OUT)
	_broom.engage_anchor()
	await _ticks(3)


func _view_is_on_p1(when: String) -> void:
	var view: Camera3D = root.get_camera_3d()
	var away: float = view.global_position.distance_to(_p1.global_position)
	_equal([_p1.is_ancestor_of(view), away < VIEW_REACH_M], [true, true],
			"the view is P1's %s: %s, %.1f m away" % [when, current_scene.get_path_to(view), away])


func _return_to_menu() -> void:
	_net.leave_room()
	await _until_menu()
	_equal([_net.local_training, _net.state, current_scene.scene_file_path],
			[false, NetworkManagerNode.OFFLINE, MENU_PATH], "leaving training returns cleanly to menu")
