extends SceneTree
## Headless check for M2.13 Accessible Comms: PingWheel (6 slices incl. SALUTE),
## WorldPing (colorblind shapes + expiry), PingSync (rate-limit & validation),
## SubtitleHud (AudioManager.sfx_played, voice talking, max 3 lines, toggle) and
## AccessibilitySettings persistence preserving [voice] and [volumes].
## Run: godot --headless --path . --script res://tests/comms_check.gd

const PING_WHEEL_SCENE: PackedScene = preload("res://scenes/comms/ping_wheel.tscn")
const WORLD_PING_SCENE: PackedScene = preload("res://scenes/comms/world_ping.tscn")
const SUBTITLE_SCENE: PackedScene = preload("res://scenes/comms/subtitle_hud.tscn")
const VOICE_SCENE: PackedScene = preload("res://scenes/voice/wizard_voice.tscn")
const ONLINE_WORLD_SCENE: PackedScene = preload("res://scenes/main/online_world.tscn")

var _passed: int = 0
var _failed: int = 0
var _chosen_pings: Array[int] = []
var _cancelled_count: int = 0
var _temp_cfg: String = "user://comms_check_settings.cfg"


func _init() -> void:
	call_deferred(&"_run")


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("PASS: %s" % msg)
	else:
		_failed += 1
		printerr("FAIL: %s" % msg)


func _run() -> void:
	var old_access_path: String = AccessibilitySettings.file_path
	var old_voice_path: String = VoiceSettings.file_path
	AccessibilitySettings.file_path = _temp_cfg
	VoiceSettings.file_path = _temp_cfg
	_remove_temp_cfg()

	await _test_accessibility_settings_preserves_voice()
	await _test_ping_wheel_radial_and_cancel()
	await _test_world_ping_shapes_and_expiry()
	await _test_subtitle_hud_sfx_and_voice()
	await _test_online_world_wiring_and_rate_limit()

	_remove_temp_cfg()
	AccessibilitySettings.file_path = old_access_path
	VoiceSettings.file_path = old_voice_path
	await process_frame
	print("COMMS SUMMARY: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _remove_temp_cfg() -> void:
	var abs_path: String = ProjectSettings.globalize_path(_temp_cfg)
	if FileAccess.file_exists(abs_path):
		DirAccess.remove_absolute(abs_path)


func _test_accessibility_settings_preserves_voice() -> void:
	var vs: VoiceSettings = VoiceSettings.new()
	vs.push_to_talk = true
	vs.input_device = "TestMic"
	vs.save()
	VoiceSettings.keep_volume("person_abc", 1.5)

	AccessibilitySettings.set_subtitles_enabled(false)
	var reloaded_acc: AccessibilitySettings = AccessibilitySettings.new()
	var reloaded_voice: VoiceSettings = VoiceSettings.new()
	_check(not reloaded_acc.subtitles_enabled, "subtitles_enabled=false persisted")
	_check(reloaded_acc.camera_shake_enabled, "camera_shake_enabled defaults true")
	_check(reloaded_voice.push_to_talk, "[voice].push_to_talk preserved")
	_check(reloaded_voice.input_device == "TestMic", "[voice].input_device preserved")
	_check(is_equal_approx(VoiceSettings.volume_of("person_abc"), 1.5),
			"[volumes] preserved")

	AccessibilitySettings.set_subtitles_enabled(true)
	_check(AccessibilitySettings.is_subtitles_enabled(), "subtitles_enabled=true restored")


func _test_ping_wheel_radial_and_cancel() -> void:
	var wheel: PingWheel = PING_WHEEL_SCENE.instantiate() as PingWheel
	root.add_child(wheel)
	await process_frame
	wheel.ping_chosen.connect(func(kind: int) -> void: _chosen_pings.append(kind))
	wheel.cancelled.connect(func() -> void: _cancelled_count += 1)

	_check(not wheel.is_open(), "wheel starts closed")
	_check(wheel.mouse_filter == Control.MOUSE_FILTER_IGNORE, "wheel ignores mouse")
	wheel.open()
	_check(wheel.is_open(), "wheel opens when unblocked")
	_check(wheel.select_from_vector(Vector2(0.1, 0.1)) == -1, "deadzone returns -1")

	var expected: Array[int] = [
		WorldPing.Kind.HERE,
		WorldPing.Kind.DANGER,
		WorldPing.Kind.LOOT,
		WorldPing.Kind.HELP,
		WorldPing.Kind.BROOM,
		WorldPing.Kind.SALUTE,
	]
	for idx: int in WorldPing.KIND_COUNT:
		var angle: float = float(idx) * (TAU / float(WorldPing.KIND_COUNT))
		var vec: Vector2 = Vector2(sin(angle), -cos(angle)) * 0.85
		wheel.open()
		var picked: int = wheel.select_from_vector(vec)
		_check(picked == expected[idx], "slice %d matches %s" % [idx, WorldPing.label_for(idx)])
		wheel.close(true)

	_check(_chosen_pings.size() == 6 and _chosen_pings[5] == WorldPing.Kind.SALUTE,
			"all 6 slices emitted including SALUTE")

	var before_cancel: int = _chosen_pings.size()
	wheel.open()
	wheel.select_from_vector(Vector2(0.0, -0.9))
	wheel.close(false)
	_check(_chosen_pings.size() == before_cancel and _cancelled_count >= 1,
			"cancel does not emit ping_chosen")

	wheel.set_blocked(true)
	wheel.open()
	_check(not wheel.is_open(), "blocked wheel does not open (gliding / voice panel)")

	wheel.queue_free()
	await process_frame


func _test_world_ping_shapes_and_expiry() -> void:
	for slot: int in WizardPalette.VARIANT_COUNT:
		var ping: WorldPing = WORLD_PING_SCENE.instantiate() as WorldPing
		root.add_child(ping)
		ping.setup(slot, WorldPing.Kind.SALUTE if slot == 3 else slot, Vector3(slot, 0.0, 0.0))
		var marker: Node3D = ping.get_node(^"MarkerRoot") as Node3D
		_check(marker.get_node_or_null("Shape%d" % slot) != null,
				"WorldPing slot %d has unique geometric shape" % slot)
		_check(ping.get_slot() == slot, "WorldPing stores slot %d" % slot)
		ping.queue_free()
	await process_frame

	var temp: WorldPing = WORLD_PING_SCENE.instantiate() as WorldPing
	root.add_child(temp)
	temp.setup(0, WorldPing.Kind.HERE, Vector3.ZERO)
	temp._process(WorldPing.LIFETIME_S + 0.1)
	await process_frame
	_check(not is_instance_valid(temp), "WorldPing frees itself after LIFETIME_S")


func _test_subtitle_hud_sfx_and_voice() -> void:
	var hud: SubtitleHud = SUBTITLE_SCENE.instantiate() as SubtitleHud
	root.add_child(hud)
	await process_frame
	_check(hud.mouse_filter == Control.MOUSE_FILTER_IGNORE, "SubtitleHud ignores mouse")

	var audio: AudioManagerNode = root.get_node(^"AudioManager") as AudioManagerNode
	for sfx_id: StringName in [&"tumble", &"arcane_horn", &"fragile_impact", &"hat_detach",
			&"beard_detach", &"spell_copy", &"chute_open", &"ping_call", &"pant",
			&"spring", &"bell"]:
		_check(SubtitleHud.SFX_CAPTIONS.has(sfx_id), "caption defined for %s" % sfx_id)

	audio.sfx_played.emit(&"tumble")
	audio.sfx_played.emit(&"arcane_horn")
	audio.sfx_played.emit(&"fragile_impact")
	audio.sfx_played.emit(&"bell")
	var texts: Array[String] = hud.get_active_texts()
	_check(texts.size() == SubtitleHud.MAX_LINES, "SubtitleHud caps at 3 lines")
	_check(texts[2] == SubtitleHud.SFX_CAPTIONS[&"bell"], "newest critical sfx shown")

	hud.add_ping_caption(0, WorldPing.Kind.SALUTE)
	_check(hud.get_active_texts().back() == "[P1 Azul]: Saudação Arcana!",
			"ping caption formatted for SALUTE")

	# Voice talking detection.
	var voice_root: ProximityVoice = root.get_node(^"Voice") as ProximityVoice
	var mock_voice: WizardVoice = VOICE_SCENE.instantiate() as WizardVoice
	mock_voice.slot = 1
	voice_root.add_child(mock_voice)
	voice_root.voices[9999] = mock_voice
	await process_frame
	var speaker: Node = mock_voice.get_node(^"TwoVoipSpeaker")
	speaker.set(&"inopusstream", true)
	hud._process(0.05)
	_check(hud.get_active_texts().has("[P2 Vermelho falando]"),
			"voice talking shows caption [P2 Vermelho falando]")
	voice_root.voices.erase(9999)
	mock_voice.queue_free()
	await process_frame

	# Fade expiry.
	hud._process(SubtitleHud.FADE_AFTER_S + 0.1)
	_check(hud.get_active_texts().is_empty(), "captions expire after FADE_AFTER_S")

	# Toggle off clears and suppresses.
	hud.set_subtitles_enabled(false)
	audio.sfx_played.emit(&"spring")
	_check(hud.get_active_texts().is_empty(), "disabled SubtitleHud suppresses captions")
	hud.set_subtitles_enabled(true)
	hud.queue_free()
	await process_frame


func _test_online_world_wiring_and_rate_limit() -> void:
	var net: NetworkManagerNode = root.get_node(^"NetworkManager") as NetworkManagerNode
	var world: Node = ONLINE_WORLD_SCENE.instantiate()
	root.add_child(world)
	await process_frame
	var ping_sync: PingSync = world.get_node_or_null(^"PingSync") as PingSync
	var wheel: PingWheel = world.get_node_or_null(^"PingWheelLayer/PingWheel") as PingWheel
	var hud: SubtitleHud = world.get_node_or_null(^"SubtitleLayer/SubtitleHud") as SubtitleHud
	_check(ping_sync != null and wheel != null and hud != null,
			"OnlineWorld wires PingSync, PingWheelLayer and SubtitleLayer")

	# Offline local fallback via wheel signal.
	if ping_sync != null and wheel != null and net.state == NetworkManagerNode.OFFLINE:
		hud.clear_all()
		var before: int = ping_sync.get_active_ping_count()
		wheel.ping_chosen.emit(WorldPing.Kind.LOOT)
		_check(ping_sync.get_active_ping_count() == before + 1, "wheel spawns WorldPing")
		_check(hud.get_active_texts() == ["[P1 Azul]: Loot / Grimório!"], "LOOT has 1 caption")
		hud.clear_all()
		wheel.ping_chosen.emit(WorldPing.Kind.SALUTE)
		var salute_pos: Vector3 = ping_sync._active_pings.back().position - Vector3(0.0, WorldPing.HEIGHT_OFFSET_M, 0.0)
		var wizard: Node3D = world.get_node(^"WizardPlayer") as Node3D
		_check(hud.get_active_texts() == ["[P1 Azul]: Saudação Arcana!"], "SALUTE has 1 caption")
		_check(salute_pos.distance_to(wizard.global_position) < 0.05, "SALUTE spawns at wizard")
		_check(ping_sync._can_accept_ping(0, WorldPing.Kind.HERE, Vector3.ONE, 10.0), "valid ping")
		ping_sync._last_ping_at[0] = 10.0
		_check(not ping_sync._can_accept_ping(0, WorldPing.Kind.DANGER, Vector3.ONE, 10.5), "rate-limit")
		_check(ping_sync._can_accept_ping(1, WorldPing.Kind.DANGER, Vector3.ONE, 10.5), "per-slot limit")
		_check(ping_sync._can_accept_ping(0, WorldPing.Kind.SALUTE, Vector3.ONE, 11.1), "cooldown ok")
		_check(not ping_sync._can_accept_ping(0, 99, Vector3.ZERO, 20.0), "bad kind rejected")
		_check(not ping_sync._can_accept_ping(0, WorldPing.Kind.HERE, Vector3(NAN, 0, 0), 20.0), "NaN rejected")
		_check(not ping_sync._can_accept_ping(-1, WorldPing.Kind.HERE, Vector3.ZERO, 20.0), "neg slot rejected")
		var before_rl: int = ping_sync.get_active_ping_count()
		ping_sync.request_ping(WorldPing.Kind.HERE, Vector3(1.0, 0.0, 1.0))
		_check(ping_sync.get_active_ping_count() == before_rl, "unregistered sender ignored")

	world.queue_free()
	await process_frame
	await process_frame
