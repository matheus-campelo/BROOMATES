class_name ProximityVoice
extends Node
## The players of a room hear each other, from the lobby to the end of the match
## (CONTRACTS 7.4). The microphone goes straight to each of them. Everyone is as loud as
## the rest, until ArenaVoice puts a voice where its wizard is.
##
## Tree: Voice (autoload, proximity_voice.tscn)
##       |- VoiceMicrophone (voice_microphone.tscn)
##       '- one WizardVoice for each other player in the room
## Outside the scenes, because changing scene would close the microphone, and because an
## RPC needs the same path in a game in the lobby and in one already in the arena.

signal voice_added(voice: WizardVoice)

## A sentence cannot be played without its first two packets, and resending a lost
## one takes longer than the sentence can wait, so the next packets carry copies.
const OPENING_COPIES: int = 3
const VOICE_SCENE: PackedScene = preload("res://scenes/voice/wizard_voice.tscn")
## How far two neighbours stand when a match starts, so that a voice does not jump there.
const SIDE_BY_SIDE_M: float = 2.2

var settings: VoiceSettings = VoiceSettings.new()
## By peer id, everyone in the room but this player.
var voices: Dictionary[int, WizardVoice] = {}

var _opening: Array[PackedByteArray] = []
var _copies_left: int = 0

@onready var microphone: VoiceMicrophone = $VoiceMicrophone
@onready var _net: NetworkManagerNode = get_node(^"/root/NetworkManager")


func _ready() -> void:
	microphone.packet_ready.connect(_send)
	_net.connection_state_changed.connect(_on_state_changed)
	_net.peer_connected_game.connect(_on_player_entered)
	_net.peer_disconnected_game.connect(_on_player_left)


## The autoloads run before the scene, so ArenaVoice has the last word on each voice.
func _process(_delta: float) -> void:
	var ears: Camera3D = get_viewport().get_camera_3d()
	if ears == null:
		return
	for voice: WizardVoice in voices.values():
		voice.sound_from(ears, ears.to_global(Vector3.FORWARD), SIDE_BY_SIDE_M)


## A voice keeps its own hold on the sound that AudioManager waits for (CONTRACTS 5.2).
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		for peer_id: int in voices.keys():
			_on_player_left(peer_id)


## Nobody listens to a player who is not in a room.
func _on_state_changed(state: StringName) -> void:
	if state == NetworkManagerNode.OFFLINE:
		microphone.close()
	elif state != NetworkManagerNode.CONNECTING:
		settings = VoiceSettings.new()
		AudioServer.output_device = VoiceSettings.plugged_in(
				settings.output_device, AudioServer.get_output_device_list())
		microphone.push_to_talk = settings.push_to_talk
		microphone.use_device(settings.input_device)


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
	for peer_id: int in voices:
		if multiplayer.get_peers().has(peer_id):
			message.rpc_id(peer_id, packet)


## Player to player: 20 ms of my voice.
@rpc("any_peer", "call_remote", "unreliable")
func hear_sound(packet: PackedByteArray) -> void:
	var voice: WizardVoice = voices.get(multiplayer.get_remote_sender_id())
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


func _on_player_entered(peer_id: int) -> void:
	if peer_id == multiplayer.get_unique_id():
		return
	var voice: WizardVoice = VOICE_SCENE.instantiate() as WizardVoice
	voice.slot = _net.slot_of(peer_id)
	voice.person = _net.person_of(peer_id)
	voice.volume = VoiceSettings.volume_of(voice.person)
	voice.start_missing.connect(func() -> void: request_start.rpc_id(peer_id))
	add_child(voice)
	voices[peer_id] = voice
	voice_added.emit(voice)


func _on_player_left(peer_id: int) -> void:
	if voices.has(peer_id):
		voices[peer_id].queue_free()
		voices.erase(peer_id)
