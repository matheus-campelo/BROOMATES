class_name ProximityVoice
extends Node
## Players hear each other by distance (CONTRACTS 7.4). The microphone goes straight
## to each player in the arena, and each of them plays it from this wizard.
##
## Tree: ProximityVoice (proximity_voice.tscn, in online_world.tscn)
##       |- VoiceMicrophone (voice_microphone.tscn)
##       |- one WizardVoice for each other player
##       '- Screen (FittedLayer) > Hud (VoiceHud), Panel (VoicePanel)

signal voice_added(voice: WizardVoice)

## A sentence cannot be played without its first two packets, and resending a lost
## one takes longer than the sentence can wait, so the next packets carry copies.
const OPENING_COPIES: int = 3
const VOICE_SCENE: PackedScene = preload("res://scenes/voice/wizard_voice.tscn")

## Nothing to stand on is below this: a wizard on foot there is falling into the abyss.
@export var abyss_y: float = -1.0

var settings: VoiceSettings = VoiceSettings.new()

var _voices: Dictionary[int, WizardVoice] = {}
var _opening: Array[PackedByteArray] = []
var _copies_left: int = 0

@onready var microphone: VoiceMicrophone = $VoiceMicrophone
@onready var _net: NetworkManagerNode = get_node(^"/root/NetworkManager")
@onready var _wizard: WizardPlayer = $"../WizardPlayer"
@onready var _input: PlayerInput = $"../WizardPlayer/PlayerInput"
@onready var _shake: WizardVoiceModifier = WizardVoiceModifier.wear($"../WizardPlayer/VisualRoot")


func _ready() -> void:
	AudioServer.output_device = VoiceSettings.plugged_in(
			settings.output_device, AudioServer.get_output_device_list())
	microphone.push_to_talk = settings.push_to_talk
	microphone.use_device(settings.input_device)
	microphone.packet_ready.connect(_send)
	(get_node(^"../WizardCrew") as WizardCrew).wizard_arrived.connect(_on_wizard_arrived)
	_net.peer_disconnected_game.connect(_on_player_left)


func _process(_delta: float) -> void:
	microphone.held = _input.voice_ptt_held
	microphone.falling = _wizard.global_position.y < abyss_y and not _wizard.is_seated()
	_shake.loudness = microphone.level() if microphone.is_talking() else 0.0
	var ears: Camera3D = get_viewport().get_camera_3d()
	for voice: WizardVoice in _voices.values():
		_place(voice, ears)
		voice.wizard.shake(voice.level())
		voice.wizard.show_talking(voice.is_talking())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"voice_mute_toggle"):
		microphone.muted = not microphone.muted


## Godot listens from the camera, which stands meters behind the wizard. The voice
## comes from where the talker is on the screen, but as far as the wizards are.
func _place(voice: WizardVoice, ears: Camera3D) -> void:
	var from: Vector3 = ears.global_position
	var apart: float = voice.wizard.global_position.distance_to(_wizard.global_position)
	voice.global_position = from + from.direction_to(voice.wizard.global_position) * apart


func _send(packet: PackedByteArray) -> void:
	if TwoVoipPacket.is_control_packet(packet):
		_opening = [packet]
		_copies_left = OPENING_COPIES
		_tell_everyone(hear_control, packet)
		return
	_tell_everyone(hear_sound, packet)
	if _opening.size() == 1:
		_opening.append(packet)
	elif _copies_left > 0:
		_copies_left -= 1
		for copy: PackedByteArray in _opening:
			_tell_everyone(hear_sound, copy)


func _tell_everyone(message: Callable, packet: PackedByteArray) -> void:
	for peer_id: int in _voices:
		if multiplayer.get_peers().has(peer_id):
			message.rpc_id(peer_id, packet)


## Player to player: 20 ms of my voice.
@rpc("any_peer", "call_remote", "unreliable")
func hear_sound(packet: PackedByteArray) -> void:
	var voice: WizardVoice = _voices.get(multiplayer.get_remote_sender_id())
	if voice != null:
		voice.receive(packet)


## Player to player: a sentence of mine starts, skips ahead or ends.
@rpc("any_peer", "call_remote", "reliable")
func hear_control(packet: PackedByteArray) -> void:
	hear_sound(packet)


## Player to player: I hear you, but not from the start of the sentence.
@rpc("any_peer", "call_remote", "reliable")
func request_start() -> void:
	var listener: int = multiplayer.get_remote_sender_id()
	if _net.slot_of(listener) < 0:
		return
	for start: PackedByteArray in microphone.sentence_so_far():
		hear_control.rpc_id(listener, start)


func _on_wizard_arrived(peer_id: int, wizard: RemoteWizard) -> void:
	var voice: WizardVoice = VOICE_SCENE.instantiate() as WizardVoice
	voice.wizard = wizard
	voice.person = _net.person_of(peer_id)
	voice.volume = VoiceSettings.volume_of(voice.person)
	voice.start_missing.connect(func() -> void: request_start.rpc_id(peer_id))
	add_child(voice)
	_voices[peer_id] = voice
	voice_added.emit(voice)


func _on_player_left(peer_id: int) -> void:
	if _voices.has(peer_id):
		_voices[peer_id].queue_free()
		_voices.erase(peer_id)
