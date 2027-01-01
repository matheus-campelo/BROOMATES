class_name VoiceProbe
extends SyncProbe
## Sits in each game process of the voice checks: speaks into the microphone of that
## game and tells the host, every physics tick, whom that game hears.

## Longer than any pause between two words of the recording.
const PAUSE_MSEC: int = 500
## The quietest voice (RMS) that counts as heard.
const AUDIBLE: float = 0.01

var spoken: SpokenVoice = null

## On the host: the slots that each game is hearing, by peer id.
var _heard: Dictionary[int, Array] = {}
## On the host: the games that are in the arena, by peer id.
var _arenas: Dictionary[int, bool] = {}
## When this game last heard each slot.
var _heard_msec: Dictionary[int, int] = {}


func _ready() -> void:
	super()
	spoken = SpokenVoice.new(room().microphone)
	room().microphone.add_child(spoken)


func _physics_process(_delta: float) -> void:
	if _net.slot_of(_me()) < 0:
		return
	for peer_id: int in room().voices:
		if room().voices[peer_id].level() > AUDIBLE:
			_heard_msec[_net.slot_of(peer_id)] = Time.get_ticks_msec()
	var world: Node = get_tree().current_scene
	tell_heard.rpc_id(NetworkManagerNode.HOST_ID, _heard_msec.keys().filter(func(slot: int) -> bool:
		return Time.get_ticks_msec() - _heard_msec[slot] < PAUSE_MSEC),
			world != null and world.scene_file_path == ONLINE_PATH)


func room() -> ProximityVoice:
	return get_node(^"/root/Voice") as ProximityVoice


func voice_of(slot: int) -> WizardVoice:
	return room().voices[_net.peer_at(slot)]


## The wizard of a guest, as the host shows it.
func remote(slot: int) -> RemoteWizard:
	return crew().wizard_at(slot) as RemoteWizard


@rpc("any_peer", "call_local", "reliable")
func tell_heard(talkers: Array, in_arena: bool) -> void:
	_heard[multiplayer.get_remote_sender_id()] = talkers
	_arenas[multiplayer.get_remote_sender_id()] = in_arena


@rpc("authority", "call_local", "reliable")
func speak(on: bool) -> void:
	spoken.speaking = on


## Holds the wizard of that game at a place.
@rpc("authority", "call_local", "reliable")
func stand_at(place: Vector3) -> void:
	wizard().set_physics_process(false)
	wizard().global_position = place


## A sentence at a rate the game does not use, and one whose numbers are words.
@rpc("authority", "call_remote", "reliable")
func forge() -> void:
	for rate: Variant in ["many", 8000]:
		var start: Array = TwoVoipPacket.make_header(TwoVoipPacket.TYPE_START, 960, 48000, 1,
				TwoVoipPacket.CHUNK_SEQUENCE_PREFIX_SIZE, 7, 0, Time.get_ticks_usec(), 12000, false)
		start[TwoVoipPacket.HeaderField.OPUS_SAMPLE_RATE] = rate
		room().hear_control.rpc_id(NetworkManagerNode.HOST_ID,
				TwoVoipPacket.encode_control_packet(start))
		for sound: int in 5:
			room().hear_sound.rpc_id(NetworkManagerNode.HOST_ID, PackedByteArray([sound, 0, 7, 1]))


## Sends, in place of each sound of that game's sentence, one that Opus cannot read.
@rpc("authority", "call_remote", "reliable")
func garble(on: bool) -> void:
	var mic: VoiceMicrophone = room().microphone
	var from: Callable = room()._send if on else _send_garbled
	var to: Callable = _send_garbled if on else room()._send
	mic.packet_ready.disconnect(from)
	mic.packet_ready.connect(to)


func _send_garbled(packet: PackedByteArray) -> void:
	if not TwoVoipPacket.is_control_packet(packet):
		packet = packet.slice(0, TwoVoipPacket.CHUNK_SEQUENCE_PREFIX_SIZE) + PackedByteArray([0xff, 0xff])
	room()._send(packet)


## The slots of the games that hear `slot`.
func listeners(slot: int) -> Array[int]:
	var found: Array[int] = []
	for listener: int in 4:
		if (_heard.get(_net.peer_at(listener), []) as Array).has(slot):
			found.append(listener)
	return found


## The slots of the games that are in the arena.
func in_arena() -> Array[int]:
	var found: Array[int] = []
	for slot: int in 4:
		if _arenas.get(_net.peer_at(slot), false):
			found.append(slot)
	return found
