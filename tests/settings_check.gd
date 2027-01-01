extends MenuCheck # seconds: 8 # green: ^SETTINGS SUMMARY: [1-9][0-9]* passed, 0 failed
## Intent: M4.6a, docs/progress/m4.md. Walk the menu and pause with gamepad events,
## change every option, then read a fresh panel and the running game. Issue 100: the
## same action names the current device without a new scene or another interaction.
## M4.9a: the menu offers the language, keeps it and changes it at once.

const BUSES: Array[String] = ["Master", "SFX", "Ambience", "Music", "UI", "Voice"]
const MENU: String = "res://scenes/main/main_menu.tscn"

var _normal: Dictionary[String, float] = {}


func _run() -> void:
	SettingsFile.path = "user://settings_check_%d.cfg" % OS.get_process_id()
	var net: NetworkManagerNode = root.get_node(^"NetworkManager") as NetworkManagerNode
	net.transport = EnetTransport.new(_port)
	VoiceSettings.keep_volume("friend", 0.5)
	change_scene_to_file(MENU)
	await _until_menu()
	for i: int in 3:
		_push_pad(JOY_BUTTON_DPAD_DOWN)
	_equal(_focused(), "SettingsButton", "the gamepad reaches settings from the menu")
	if _failed == 0:
		await _choose()
	if _failed == 0:
		await _in_training()
	if _failed == 0:
		await _in_lobby(net)
	DirAccess.remove_absolute(SettingsFile.path)
	_finish("SETTINGS")


func _choose() -> void:
	_push_pad(JOY_BUTTON_A)
	await process_frame
	for bus: String in BUSES:
		_normal[bus] = AudioServer.get_bus_volume_linear(AudioServer.get_bus_index(bus))
		_equal(_focused(), bus, "focus on " + bus)
		await _tap_menu_pad(JOY_BUTTON_DPAD_LEFT)
		_push_pad(JOY_BUTTON_DPAD_DOWN)
	_equal(_focused(), "Language", "all six sliders lead to the language")
	if _failed > 0:
		return
	await _next_choice()
	_equal([SettingsFile.language(SettingsFile.read()), tr("Voltar")], ["en", "Back"],
			"English is kept and takes effect at once")
	await _tap_menu_pad(JOY_BUTTON_A)
	await _tap_menu_pad(JOY_BUTTON_DPAD_UP)
	await _tap_menu_pad(JOY_BUTTON_A)
	_equal(tr("Voltar"), "Voltar", "Portuguese comes back")
	_push_pad(JOY_BUTTON_DPAD_DOWN)
	_equal(_focused(), "Preset", "the language leads to the graphics preset")
	if _failed > 0:
		return
	await _next_choice(JOY_BUTTON_DPAD_UP)
	_equal(root.scaling_3d_scale, 0.75, "low takes effect in the menu")
	_push_pad(JOY_BUTTON_DPAD_DOWN)
	await _tap_menu_pad(JOY_BUTTON_DPAD_RIGHT)
	_push_pad(JOY_BUTTON_DPAD_DOWN)
	_push_pad(JOY_BUTTON_A)
	_push_pad(JOY_BUTTON_DPAD_DOWN)
	_push_pad(JOY_BUTTON_DPAD_DOWN)
	_equal(_focused(), "Size", "the gamepad reaches caption size")
	await _next_choice()
	_push_pad(JOY_BUTTON_DPAD_UP)
	_push_pad(JOY_BUTTON_A)
	_push_pad(JOY_BUTTON_B)
	_equal(_focused(), "SettingsButton", "B returns to the same button")
	var saved: ConfigFile = SettingsFile.read()
	for bus: String in BUSES:
		_equal(saved.get_value("audio", bus), 95, bus + " was saved")
		var now: float = AudioServer.get_bus_volume_linear(AudioServer.get_bus_index(bus))
		_equal(is_equal_approx(now, _normal[bus] * 0.95), true, bus + " keeps its mix")
	_equal([saved.get_value("graphics", "preset"), saved.get_value("camera", "sensitivity"),
			saved.get_value("accessibility", "camera_shake"), saved.get_value("accessibility", "captions"),
			saved.get_value("accessibility", "caption_size"), VoiceSettings.volume_of("friend")],
			["LOW", 105, false, false, 32, 0.5], "every option survives alongside a friend's volume")


func _next_choice(way: JoyButton = JOY_BUTTON_DPAD_DOWN) -> void:
	var choice: OptionButton = root.gui_get_focus_owner() as OptionButton
	if choice == null:
		_equal(_focused(), "OptionButton", "a selection list has focus")
		return
	await _tap_menu_pad(JOY_BUTTON_A)
	await _tap_menu_pad(way)
	await _tap_menu_pad(JOY_BUTTON_A)
	await _until(func() -> bool: return not choice.get_popup().visible)


func _in_training() -> void:
	_push_pad(JOY_BUTTON_DPAD_UP)
	_push_pad(JOY_BUTTON_A)
	await _until(func() -> bool: return current_scene != null and current_scene.has_node(^"ArenaVoice"))
	var panel: VoicePanel = current_scene.get_node(^"ArenaVoice/Screen/Panel") as VoicePanel
	var wizard: WizardPlayer = current_scene.get_node(^"WizardPlayer") as WizardPlayer
	var controls: PlayerInput = wizard.get_node(^"PlayerInput") as PlayerInput
	var audio: AudioManagerNode = root.get_node(^"AudioManager") as AudioManagerNode
	var captions: CaptionList = current_scene.find_children("*", "CaptionList", true, false)[0]
	audio.play_at(&"arcane_horn", wizard.global_position)
	_equal([root.scaling_3d_scale, captions.get_child_count()], [0.75, 0], "training starts low without captions")
	_check_camera(wizard, controls)
	_push_pad(JOY_BUTTON_START)
	await process_frame
	for step: int in 10:
		if _focused() == "SettingsButton":
			break
		_push_pad(JOY_BUTTON_DPAD_DOWN)
	_equal(_focused(), "SettingsButton", "pause leads to settings")
	if _failed > 0:
		return
	_push_pad(JOY_BUTTON_A)
	await process_frame
	var settings: SettingsPanel = panel.get_node(^"SettingsPanel") as SettingsPanel
	_equal((settings.get_node(^"%Language") as OptionButton).disabled, true,
			"the language is chosen in the menu, before a game composes its texts")
	for bus: String in BUSES:
		_equal((settings.find_child(bus, true, false) as HSlider).value, 95.0, "reopened " + bus)
	_equal([(settings.get_node(^"%Preset") as OptionButton).text,
			(settings.get_node(^"%Sensitivity") as HSlider).value, (settings.get_node(^"%Shake") as Button).button_pressed,
			(settings.get_node(^"%Captions") as Button).button_pressed, (settings.get_node(^"%Size") as OptionButton).text],
			["Baixo", 105.0, false, false, "Grande"], "a new panel restores every choice")
	var box: Control = settings.get_node(^"Box") as Control
	_equal(box.size.x < settings.size.x / 2.0 and box.size.y <= settings.size.y, true,
			"the pause choices fit beside the match")
	MenuCheck.click_control(settings.get_node(^"%Captions"))
	_push_pad(JOY_BUTTON_B)
	_equal([_focused(), controls.is_local_enabled(), paused], ["SettingsButton", false, false],
			"back to pause, without passing the button to the wizard or stopping the room")
	_push_key(KEY_ESCAPE)
	audio.play_at(&"arcane_horn", wizard.global_position)
	_equal([controls.is_local_enabled(), captions.get_child_count()], [true, 1], "resume with captions")
	if captions.get_child_count() > 0:
		var text: Label = captions.get_child(0).get_node(^"Row/Caption") as Label
		_equal([text.text, text.get_theme_font_size(&"font_size")], ["Buzina", 32], "large caption in play")
	var hud: PlayerHud = wizard.get_node(^"PlayerHud") as PlayerHud
	await _ticks(2)
	_equal(hud.get_prompt_text().contains("[G] Contrato"), true, "keyboard shows the contract key")
	_push_pad(JOY_BUTTON_LEFT_SHOULDER)
	await _ticks(2)
	_equal(hud.get_prompt_text().contains("[Back] Contrato"), true, "same prompt, now for the gamepad")
	await _on_the_broom(wizard, hud)
	_push_key(KEY_ESCAPE)
	await process_frame
	MenuCheck.click_control(panel.get_node(^"%LeaveButton"))
	await _until_menu()
	_equal(_focused(), "CreateButton", "the mouse leaves training for the menu")


func _on_the_broom(wizard: WizardPlayer, hud: PlayerHud) -> void:
	var broom: Broom = current_scene.get_node(^"Broom") as Broom
	wizard.global_position = broom.global_position + Vector3(0.0, 0.1, 1.6)
	await _until(func() -> bool: return hud.get_prompt_text().contains("[X] Embarcar"))
	_equal(hud.get_prompt_text().contains("[X] Embarcar"), true, "the prompt names the boarding button")
	press_pad(JOY_BUTTON_X, true)
	await _until(wizard.is_seated)
	press_pad(JOY_BUTTON_X, false)
	await _until(func() -> bool: return hud.get_prompt_text().contains("[RB] guincho"))
	_equal([wizard.is_seated(), hud.get_prompt_text().contains("[RT] turbo"),
			hud.get_prompt_text().contains("[RB] guincho"), hud.get_landing_text().contains("[X]")],
			[true, true, true, true], "the real seat names its trigger, shoulder and exit button")
	_push_key(KEY_TAB)
	await _ticks(2)
	_equal([hud.get_prompt_text().contains("[Shift] turbo"), hud.get_prompt_text().contains("[Clique] guincho"),
			hud.get_landing_text().contains("[E]")], [true, true, true], "same seat and landing state, now on keyboard")


func _check_camera(wizard: WizardPlayer, controls: PlayerInput) -> void:
	var rig: ThirdPersonCamera = wizard.get_node(^"CameraRig") as ThirdPersonCamera
	var camera: Camera3D = rig.get_node(^"SpringArm3D/Camera3D") as Camera3D
	var start: float = rig.get_target_yaw()
	controls.look_vector = Vector2.RIGHT
	rig.add_shake(1.0)
	rig._process(0.1)
	controls.look_vector = Vector2.ZERO
	_equal(is_equal_approx(angle_difference(start, rig.get_target_yaw()),
			-rig.gamepad_sensitivity * 0.1 * 1.05), true, "full stick turns at the saved sensitivity")
	_equal([camera.h_offset, camera.v_offset, camera.rotation.z], [0.0, 0.0, 0.0],
			"impact leaves the camera still with shake off")


func _in_lobby(net: NetworkManagerNode) -> void:
	net.create_room()
	await _until(func() -> bool: return current_scene.has_node(^"Lobby"))
	_push_pad(JOY_BUTTON_START)
	await process_frame
	var panel: VoicePanel = current_scene.get_node(^"Lobby/Screen/VoicePanel") as VoicePanel
	MenuCheck.click_control(panel.get_node(^"%SettingsButton"))
	_equal(_focused(), "Master", "the mouse reaches settings in the room")
	_push_pad(JOY_BUTTON_B)
	_push_pad(JOY_BUTTON_B)
	_equal([net.state, _focused()], [NetworkManagerNode.HOSTING, "VoiceButton"], "back to the room, still hosting")
	net.leave_room()
	await _until_menu()
