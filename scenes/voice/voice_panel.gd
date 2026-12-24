class_name VoicePanel
extends Control
## The voice choices, opened with pause_menu over a corner of the arena: the match
## goes on behind it, so the wizard only stops listening to the controls.
##
## Tree: VoicePanel (Control, fills the window to catch a click outside, after Hud)
##       '- Box (PanelContainer) > Rows (VBoxContainer)
##            |- Title, Talk > OpenButton, HoldButton, MuteButton
##            |- Devices (GridContainer) > OutputDevice, InputDevice, Level
##            |- Help (VBoxContainer) > Text, SystemButton
##            |- Others (VoiceList)
##            '- BackButton

const SYSTEM_DEVICE: String = "Padrão do sistema"
const WINDOWS_PRIVACY: String = "ms-settings:privacy-microphone"
const HELP_WINDOWS: String = ("Nenhum som chega do microfone. Confira se ele está ligado e se o "
		+ "Windows deixa aplicativos da área de trabalho usarem o microfone.")
const HELP_LINUX: String = ("Nenhum som chega do microfone. Confira se ele está ligado e se é a "
		+ "entrada escolhida no som do sistema.")

@onready var _voice: ProximityVoice = owner as ProximityVoice
@onready var _input: PlayerInput = _voice.get_node(^"../WizardPlayer/PlayerInput")
@onready var _hud: VoiceHud = $"../Hud"
@onready var _open: Button = %OpenButton
@onready var _hold: Button = %HoldButton
@onready var _mute: Button = %MuteButton
@onready var _input_device: OptionButton = %InputDevice
@onready var _output_device: OptionButton = %OutputDevice
@onready var _level: ProgressBar = %Level
@onready var _help: Control = %Help
@onready var _others: VoiceList = %Others


func _ready() -> void:
	theme = HudTheme.build()
	var frame: StyleBoxFlat = HudTheme.label_panel_style()
	frame.bg_color.a = 1.0  # a name in the arena would show behind the text
	frame.set_content_margin_all(24.0)
	($Box as PanelContainer).add_theme_stylebox_override(&"panel", frame)
	hide()
	_open.pressed.connect(_talk.bind(false, false))
	_hold.pressed.connect(_talk.bind(true, false))
	_mute.pressed.connect(func() -> void: _voice.microphone.muted = true)
	_input_device.item_selected.connect(_on_input_chosen)
	_output_device.item_selected.connect(_on_output_chosen)
	_level.max_value = VoiceGlyph.FULL_RMS
	var on_windows: bool = OS.has_feature("windows")
	(%HelpText as Label).text = HELP_WINDOWS if on_windows else HELP_LINUX
	%SystemButton.visible = on_windows
	%SystemButton.pressed.connect(OS.shell_open.bind(WINDOWS_PRIVACY))
	%BackButton.pressed.connect(_set_open.bind(false))
	_voice.voice_added.connect(_others.add)


func _process(_delta: float) -> void:
	var microphone: VoiceMicrophone = _voice.microphone
	_open.set_pressed_no_signal(not microphone.muted and not microphone.push_to_talk)
	_hold.set_pressed_no_signal(not microphone.muted and microphone.push_to_talk)
	_mute.set_pressed_no_signal(microphone.muted)
	_level.value = maxf(microphone.level(), _level.value * 0.85)
	_help.visible = not microphone.is_working()


func _unhandled_input(event: InputEvent) -> void:
	if (event.is_action_pressed(&"pause_menu")
			or visible and event.is_action_pressed(&"ui_cancel")):
		_set_open(not visible)
		get_viewport().set_input_as_handled()
	elif visible and event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()  # the d-pad moves in here, it does not mute


## A click outside the box.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.is_pressed():
		_set_open(false)
		_input.gate.skip_click(_input)
		accept_event()


func _set_open(opened: bool) -> void:
	visible = opened
	_hud.show_talkers(not opened)
	_input.set_local_enabled(not opened)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if opened else Input.MOUSE_MODE_CAPTURED
	if not opened:
		return
	if not _voice.microphone.is_working():
		_voice.microphone.reopen()
	_list(_input_device, AudioServer.get_input_device_list(), AudioServer.input_device)
	_list(_output_device, AudioServer.get_output_device_list(), AudioServer.output_device)
	(_hold if _voice.microphone.push_to_talk else _open).grab_focus()


func _talk(push_to_talk: bool, muted: bool) -> void:
	_voice.microphone.push_to_talk = push_to_talk
	_voice.microphone.muted = muted
	_voice.settings.push_to_talk = push_to_talk
	_voice.settings.save()


func _on_input_chosen(index: int) -> void:
	_voice.settings.input_device = _input_device.get_item_metadata(index)
	_voice.settings.save()
	_voice.microphone.use_device(_voice.settings.input_device)


func _on_output_chosen(index: int) -> void:
	_voice.settings.output_device = _output_device.get_item_metadata(index)
	_voice.settings.save()
	AudioServer.output_device = _voice.settings.output_device


static func _list(choices: OptionButton, devices: PackedStringArray, current: String) -> void:
	choices.clear()
	for device: String in devices:
		choices.add_item(SYSTEM_DEVICE if device == VoiceSettings.ANY_DEVICE else device)
		choices.set_item_metadata(-1, device)
		if device == current:
			choices.select(choices.item_count - 1)
