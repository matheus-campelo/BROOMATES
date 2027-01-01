class_name ArenaVoice
extends Node
## In the arena a voice comes from its wizard: by distance, cut off in the abyss, and
## seen on the hat and beard (CONTRACTS 7.4). Whoever is not in the arena yet is heard
## as in the lobby.
##
## Tree: ArenaVoice (arena_voice.tscn, in online_world.tscn)
##       '- Screen (FittedLayer) > Hud (VoiceHud), Panel (VoicePanel)
## After WizardPlayer: pause_menu has to reach the panel before the wizard's camera.

@onready var _voice: ProximityVoice = get_node(^"/root/Voice")
@onready var _arena: GreyboxArena = $"../GreyboxArena"
@onready var _crew: WizardCrew = $"../WizardCrew"
@onready var _wizard: WizardPlayer = $"../WizardPlayer"
@onready var _input: PlayerInput = $"../WizardPlayer/PlayerInput"
@onready var _hud: VoiceHud = $Screen/Hud
@onready var _panel: VoicePanel = $Screen/Panel
@onready var _shake: WizardVoiceModifier = WizardVoiceModifier.wear($"../WizardPlayer/VisualRoot")


func _ready() -> void:
	_panel.player = _input
	_panel.in_game(get_node(^"/root/NetworkManager") as NetworkManagerNode)
	_panel.toggled.connect(func(opened: bool) -> void: _hud.visible = not opened)


func _exit_tree() -> void:
	_voice.microphone.falling = false


func _process(_delta: float) -> void:
	_voice.microphone.held = _input.voice_ptt_held
	_voice.microphone.falling = (_arena.is_in_abyss(_wizard.global_position)
			and not _wizard.is_seated())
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
