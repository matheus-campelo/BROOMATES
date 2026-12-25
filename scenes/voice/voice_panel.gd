class_name VoicePanel
extends SidePanel
## The voice choices, over a corner of the lobby or of the match.
##
## Tree: VoicePanel (voice_panel.tscn)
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

@onready var _voice: ProximityVoice = get_node(^"/root/Voice")
@onready var _open: Button = %OpenButton
@onready var _hold: Button = %HoldButton
@onready var _mute: Button = %MuteButton
@onready var _input_device: OptionButton = %InputDevice
@onready var _output_device: OptionButton = %OutputDevice
@onready var _level: ProgressBar = %Level
@onready var _help: Control = %Help
@onready var _shake_btn: Button = %ShakeButton
@onready var _subtitles_btn: Button = %SubtitlesButton


func _ready() -> void:
	super()
	_open.pressed.connect(_talk.bind(false, false))
	_hold.pressed.connect(_talk.bind(true, false))
	_mute.pressed.connect(func() -> void: _voice.microphone.muted = true)
	_input_device.item_selected.connect(_on_input_chosen)
	_output_device.item_selected.connect(_on_output_chosen)
	_shake_btn.toggled.connect(_on_shake_toggled)
	_subtitles_btn.toggled.connect(_on_subtitles_toggled)
	_level.max_value = VoiceGlyph.FULL_RMS
	var on_windows: bool = OS.has_feature("windows")
	(%HelpText as Label).text = HELP_WINDOWS if on_windows else HELP_LINUX
	%SystemButton.visible = on_windows
	%SystemButton.pressed.connect(OS.shell_open.bind(WINDOWS_PRIVACY))


func _process(_delta: float) -> void:
	var microphone: VoiceMicrophone = _voice.microphone
	_open.set_pressed_no_signal(not microphone.muted and not microphone.push_to_talk)
	_hold.set_pressed_no_signal(not microphone.muted and microphone.push_to_talk)
	_mute.set_pressed_no_signal(microphone.muted)
	_level.value = maxf(microphone.level(), _level.value * 0.85)
	_help.visible = not microphone.is_working()


func _on_opened() -> void:
	if not _voice.microphone.is_working():
		_voice.microphone.reopen()
	_list(_input_device, AudioServer.get_input_device_list(), AudioServer.input_device)
	_list(_output_device, AudioServer.get_output_device_list(), AudioServer.output_device)
	var access: AccessibilitySettings = AccessibilitySettings.new()
	_shake_btn.set_pressed_no_signal(access.camera_shake_enabled)
	_subtitles_btn.set_pressed_no_signal(access.subtitles_enabled)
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


func _on_shake_toggled(enabled: bool) -> void:
	AccessibilitySettings.set_camera_shake_enabled(enabled)
	for node: Node in get_tree().root.find_children("*", "CameraJuice", true, false):
		(node as CameraJuice).set_shake_enabled(enabled)


func _on_subtitles_toggled(enabled: bool) -> void:
	AccessibilitySettings.set_subtitles_enabled(enabled)
	for node: Node in get_tree().root.find_children("*", "SubtitleHud", true, false):
		(node as SubtitleHud).set_subtitles_enabled(enabled)


static func _list(choices: OptionButton, devices: PackedStringArray, current: String) -> void:
	choices.clear()
	for device: String in devices:
		choices.add_item(SYSTEM_DEVICE if device == VoiceSettings.ANY_DEVICE else device)
		choices.set_item_metadata(-1, device)
		if device == current:
			choices.select(choices.item_count - 1)
