class_name ArenaVoice
extends Node
## In the arena a voice comes from its wizard: by distance, cut off in the abyss, and
## seen on the hat and beard (CONTRACTS 7.4). Whoever is not in the arena yet is heard
## as in the lobby.
##
## Tree: ArenaVoice (arena_voice.tscn, in online_world.tscn)
##       '- Screen (FittedLayer) > Hud (VoiceHud), Panel (VoicePanel)
## Last in the arena: pause_menu has to reach the panel before the wizard's camera.

## Nothing to stand on is below this: a wizard on foot there is falling into the abyss.
@export var abyss_y: float = -1.0

@onready var _voice: ProximityVoice = get_node(^"/root/Voice")
@onready var _crew: WizardCrew = $"../WizardCrew"
@onready var _wizard: WizardPlayer = $"../WizardPlayer"
@onready var _input: PlayerInput = $"../WizardPlayer/PlayerInput"
@onready var _hud: VoiceHud = $Screen/Hud
@onready var _panel: VoicePanel = $Screen/Panel
@onready var _shake: WizardVoiceModifier = WizardVoiceModifier.wear($"../WizardPlayer/VisualRoot")


func _ready() -> void:
	_panel.toggled.connect(_on_panel_toggled)
	_panel.clicked_outside.connect(func() -> void: _input.gate.skip_click(_input))


func _exit_tree() -> void:
	_voice.microphone.falling = false


func _process(_delta: float) -> void:
	_voice.microphone.held = _input.voice_ptt_held
	_voice.microphone.falling = _wizard.global_position.y < abyss_y and not _wizard.is_seated()
	_shake.loudness = _voice.microphone.sent_level()
	for peer_id: int in _voice.voices:
		var wizard: RemoteWizard = _crew.wizard_of(peer_id) as RemoteWizard
		# One that waits asleep is in the seat, but its player is still on the way back.
		if wizard != null and wizard.player == peer_id:
			_speak_as(wizard, _voice.voices[peer_id])


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause_menu"):
		_panel.set_open(true)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"voice_mute_toggle"):
		_voice.microphone.muted = not _voice.microphone.muted


## From where the talker is on the screen, but as far as the wizards are: the camera
## stands meters behind this one.
func _speak_as(wizard: RemoteWizard, voice: WizardVoice) -> void:
	voice.sound_from(get_viewport().get_camera_3d(), wizard.global_position,
			wizard.global_position.distance_to(_wizard.global_position))
	wizard.shake(voice.level())
	wizard.show_talking(voice.is_talking())


## The match goes on behind the panel, so the wizard only stops listening to the controls.
func _on_panel_toggled(opened: bool) -> void:
	_hud.show_talkers(not opened)
	_input.set_local_enabled(not opened)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if opened else Input.MOUSE_MODE_CAPTURED
