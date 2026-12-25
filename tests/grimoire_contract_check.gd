extends RoomCheck
## Headless check for M2.4: Grimoire, GuildContract diegetic reading, SpellAltar 3.0 s
## transcription, 60 s abyss float beacon (+ leaky_bucket on night 1), and contract sync.
## Run: godot --headless --path . --script res://tests/grimoire_contract_check.gd

const WORLD_PATH: String = "res://scenes/main/online_world.tscn"

var _world: Node3D
var _wizard: WizardPlayer
var _input: PlayerInput
var _hands: CarryHands
var _camera: ThirdPersonCamera
var _reader: DiegeticReader
var _grimoire: Grimoire
var _sync: GrimoireSync
var _altar: SpellAltar
var _net: NetworkManagerNode
var _game: GameManagerNode
var _economy: EconomyManagerNode


func _run() -> void:
	Engine.max_fps = 60
	_net = root.get_node(^"NetworkManager") as NetworkManagerNode
	_game = root.get_node(^"GameManager") as GameManagerNode
	_economy = root.get_node(^"EconomyManager") as EconomyManagerNode
	_net.transport = EnetTransport.new(_port)
	var guest_net: NetworkManagerNode = _new_game(_port, "guest")
	await _gather([_net, guest_net] as Array[NetworkManagerNode])
	change_scene_to_file(WORLD_PATH)
	await scene_changed
	_world = current_scene
	_wizard = _world.get_node(^"WizardPlayer") as WizardPlayer
	_input = _wizard.get_node(^"PlayerInput") as PlayerInput
	_hands = CarryHands.of(_wizard)
	_camera = _wizard.get_node(^"CameraRig") as ThirdPersonCamera
	_reader = _wizard.get_node(^"DiegeticReader") as DiegeticReader
	_grimoire = _world.get_node(^"Crates/Grimoire") as Grimoire
	_sync = _world.get_node(^"GrimoireSync") as GrimoireSync
	_altar = _world.get_node(^"Route/Island/Altars/Altar1") as SpellAltar
	await _until(func() -> bool: return _wizard.is_on_floor())
	_test_contract_replication()
	await _test_diegetic_reading()
	await _test_transcription_cancel_and_complete()
	await _test_float_and_loss_night_one()
	await _test_night_reset()
	_net.leave_room()
	_finish("GRIMOIRE")


func _test_contract_replication() -> void:
	_game.start_night(1, 1)
	_economy.balance = 120
	_sync._broadcast_contract()
	await _ticks(4)
	var data: Dictionary = _reader.get_contract_data()
	_equal([data[&"cycle"], data[&"night"], data[&"balance"]], [1, 1, 120],
		"contract snapshot reflects host cycle, night and balance")
	var label: Label3D = _reader.get_contract().get_node(^"FrontLabel") as Label3D
	_equal(label.text.contains("120 moedas"), true, "GuildContract 3D text shows balance")


func _test_diegetic_reading() -> void:
	_equal(_hands.get_held_body(), null, "wizard starts empty-handed")
	await _hold_input({&"inspect_grimoire": true}, 3)
	_equal(_reader.get_mode(), DiegeticReader.ReadMode.NONE,
		"inspect_grimoire does nothing without holding the Grimoire")
	await _hold_input({&"inspect_contract": true}, 3)
	_equal([_reader.get_mode(), _reader.get_contract().visible, paused],
		[DiegeticReader.ReadMode.CONTRACT, true, false],
		"inspect_contract opens diegetic paper without pausing")
	_equal(_camera.framing_targets().x < _camera.default_length, true,
		"inspect_contract zooms camera over the shoulder")
	await _ticks(4)
	_equal([_reader.get_mode(), _reader.get_contract().visible],
		[DiegeticReader.ReadMode.NONE, false],
		"releasing inspect_contract returns to ON_FOOT")
	_hands.grab_body(_grimoire)
	await _hold_input({
		&"inspect_grimoire": true, &"move": Vector2(0.0, -1.0),
		&"grab_held": true, &"throw_held": true, &"cast_edge": true,
		&"jump_held": true, &"sprint": true,
	}, 3)
	_equal([_reader.get_mode(), _grimoire.is_open()],
		[DiegeticReader.ReadMode.GRIMOIRE, true],
		"inspect_grimoire opens held Grimoire in INSPECTING state")
	_equal([_input.grab_held, _input.throw_held, _input.cast_just_pressed,
		_input.jump_held, _input.sprint_held, _input.move_vector.y < 0.0],
		[false, false, false, false, false, true],
		"INSPECTING blocks grab/throw/cast/jump/sprint while allowing move")
	await _ticks(4)
	_equal([_reader.get_mode(), _grimoire.is_open()],
		[DiegeticReader.ReadMode.NONE, false],
		"releasing inspect_grimoire closes Grimoire")
	_hands.release_held(Vector3.ZERO)


func _test_transcription_cancel_and_complete() -> void:
	_game.start_night(1, 1)
	_game.depart()
	_wizard.global_position = _altar.global_position + Vector3(0.0, 0.2, 1.4)
	_hands.grab_body(_grimoire)
	await _ticks(2)
	await _hold_input({&"interact_edge": true, &"interact_held": true}, 1)
	await _hold_input({&"interact_held": true}, 55)
	_equal([_hands.get_held_body() == _grimoire, _altar.is_channeling()],
		[true, true], "holding E near altar keeps Grimoire in hands and channels")
	await _ticks(6)
	_equal([_grimoire.entries.size(), _altar.spent, _altar.is_channeling()],
		[0, false, false], "releasing E before 3 s writes nothing and resets altar")
	_sync.request_transcribe.rpc_id(NetworkManagerNode.HOST_ID, 0, true)
	await _until(func() -> bool: return _altar.spent, 5.0)
	_equal([_altar.spent, _grimoire.entries.size(),
		_grimoire.charges[0] if _grimoire.charges.size() > 0 else -1],
		[true, 1, 1], "3.0 s transcription spends altar and adds spell +1 charge")
	_sync.request_transcribe.rpc_id(NetworkManagerNode.HOST_ID, 0, true)
	await _ticks(15)
	_equal(_grimoire.entries.size(), 1, "second use of spent altar is refused")
	_hands.release_held(Vector3.ZERO)


func _test_float_and_loss_night_one() -> void:
	_grimoire.freeze = false
	_grimoire.global_position = Vector3(15.0, -3.0, 16.0)
	await _until(func() -> bool: return _grimoire.float_state == Grimoire.FloatState.FLOATING, 2.0)
	_equal([_grimoire.float_state, _grimoire.freeze,
		_grimoire.get_collision_layer_value(WinchAim.TARGET_LAYER)],
		[Grimoire.FloatState.FLOATING, true, true],
		"dropped Grimoire floats frozen with winch_target layer enabled")
	var floater: GrimoireFloat = GrimoireFloat.new()
	var changed: bool = floater.tick(0.016, _grimoire, true, true, _game, _economy)
	_equal([changed, _grimoire.float_state, _grimoire.freeze],
		[true, Grimoire.FloatState.NORMAL, false],
		"winch rescue cancels float and unfreezes Grimoire")
	_grimoire.global_position = Vector3(15.0, -3.0, 16.0)
	await _until(func() -> bool: return _grimoire.float_state == Grimoire.FloatState.FLOATING, 2.0)
	_hands.grab_body(_grimoire)
	await _until(func() -> bool: return _grimoire.float_state == Grimoire.FloatState.NORMAL, 2.0)
	_equal(_grimoire.float_state, Grimoire.FloatState.NORMAL, "hand rescue cancels float")
	_hands.release_held(Vector3.ZERO)
	_grimoire.global_position = Vector3(15.0, -3.0, 16.0)
	await _until(func() -> bool: return _grimoire.float_state == Grimoire.FloatState.FLOATING, 2.0)
	_grimoire.set_float_state(Grimoire.FloatState.FLOATING, 0.05)
	await _until(func() -> bool: return _grimoire.float_state == Grimoire.FloatState.LOST, 2.0)
	_equal([_grimoire.float_state, _grimoire.visible,
		_economy.cosmetics_unlocked.has(&"leaky_bucket")],
		[Grimoire.FloatState.LOST, false, true],
		"expired float marks LOST and unlocks leaky_bucket on night 1")


func _test_night_reset() -> void:
	_sync.reset_for_night()
	await _ticks(4)
	_equal([_altar.spent, _grimoire.float_state, _grimoire.visible, _grimoire.entries.size()],
		[false, Grimoire.FloatState.NORMAL, true, 0],
		"reset_for_night restores altar and fresh Grimoire")


func _hold_input(data: Dictionary, ticks: int) -> void:
	for _i: int in ticks:
		_input.inject_snapshot_data(data)
		await physics_frame


func _ticks(count: int) -> void:
	for _i: int in count:
		await physics_frame
