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
## When this game last heard each slot.
var _heard_msec: Dictionary[int, int] = {}


func _physics_process(_delta: float) -> void:
	var world: Node = get_tree().current_scene
	if world == null or world.scene_file_path != ONLINE_PATH or _net.slot_of(_me()) < 0:
		return
	if spoken == null:
		spoken = SpokenVoice.new(room().microphone)
		room().microphone.add_child(spoken)
	for peer_id: int in room()._voices:
		if room()._voices[peer_id].level() > AUDIBLE:
			_heard_msec[_net.slot_of(peer_id)] = Time.get_ticks_msec()
	tell_heard.rpc_id(NetworkManagerNode.HOST_ID, _heard_msec.keys().filter(func(slot: int) -> bool:
		return Time.get_ticks_msec() - _heard_msec[slot] < PAUSE_MSEC))


func room() -> ProximityVoice:
	return get_tree().current_scene.get_node(^"ProximityVoice") as ProximityVoice


func voice_of(slot: int) -> WizardVoice:
	return room()._voices[_net.peer_at(slot)]


@rpc("any_peer", "call_local", "reliable")
func tell_heard(talkers: Array) -> void:
	_heard[multiplayer.get_remote_sender_id()] = talkers


@rpc("authority", "call_local", "reliable")
func speak(on: bool) -> void:
	spoken.speaking = on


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


## The slots of the games that hear `slot`.
func listeners(slot: int) -> Array[int]:
	var found: Array[int] = []
	for listener: int in 4:
		if (_heard.get(_net.peer_at(listener), []) as Array).has(slot):
			found.append(listener)
	return found
