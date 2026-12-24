extends Node
## Traffic of a four-player session around the broom: wizard states, inputs and
## Opus voice. Everyone talks at once and the host passes every voice on, so its
## upload is a ceiling: in the game voice goes straight between players. Also
## probes round trip and loss.

const STATE_BYTES: int = 24
const INPUT_BYTES: int = 12
const VOICE_FRAME: int = 960
const VOICE_FRAME_S: float = 0.02
const VOICE_BITRATE: int = 12000
const PING_S: float = 0.1
const STATE_S: float = 1.0 / 30.0

var active: bool = false
var rtts_ms: PackedFloat64Array = []
var pings_sent: int = 0
## Both as of the newest answer, so pings still in flight never count as lost.
var newest_ping_answered: int = 0
var pings_seen_by_host: int = 0

var _voice_packets: Array[PackedByteArray] = []
var _voice_index: int = 0
var _voice_due: float = 0.0
var _ping_due: float = 0.0
var _state_due: float = 0.0
var _host_ping_counts: Dictionary[int, int] = {}


func load_speech(path: String) -> void:
	var stream: AudioStreamWAV = AudioStreamWAV.load_from_file(path)
	var encoder: Object = ClassDB.instantiate(&"TwoVoipOpusEncoder")
	assert(stream.mix_rate == 48000 and not stream.stereo and encoder != null)
	encoder.call(&"initialize", 48000, 1, VOICE_FRAME)
	encoder.call(&"set_bitrate", VOICE_BITRATE)
	for start: int in range(0, stream.data.size() / 2 - VOICE_FRAME, VOICE_FRAME):
		var chunk: PackedVector2Array = []
		for i: int in VOICE_FRAME:
			var level: float = stream.data.decode_s16((start + i) * 2) / 32768.0
			chunk.append(Vector2(level, level))
		_voice_packets.append(encoder.call(&"encode_chunk", chunk, PackedByteArray([0, 0])))


func _process(delta: float) -> void:
	if not active:
		return
	_state_due += delta
	_voice_due += delta
	_ping_due += delta
	if _state_due >= STATE_S:
		_state_due = fmod(_state_due, STATE_S)
		_send_state()
	while _voice_due >= VOICE_FRAME_S:
		_voice_due -= VOICE_FRAME_S
		_send_voice()
	if _ping_due >= PING_S and not multiplayer.is_server():
		_ping_due = 0.0
		pings_sent += 1
		_ping.rpc_id(1, pings_sent, Time.get_ticks_usec())


func _send_state() -> void:
	if multiplayer.is_server():
		_wizard_states.rpc(_filler(STATE_BYTES * 4))
	else:
		_submit_state.rpc_id(1, _filler(STATE_BYTES + INPUT_BYTES))


func _send_voice() -> void:
	if _voice_packets.is_empty():
		return
	var packet: PackedByteArray = _voice_packets[_voice_index]
	_voice_index = (_voice_index + 1) % _voice_packets.size()
	if multiplayer.is_server():
		_relay_voice.rpc(1, packet)
	else:
		_submit_voice.rpc_id(1, packet)


func _filler(size: int) -> PackedByteArray:
	var bytes: PackedByteArray = []
	bytes.resize(size)
	return bytes


@rpc("any_peer", "call_remote", "unreliable", 2)
func _submit_state(_state: PackedByteArray) -> void:
	pass


@rpc("authority", "call_remote", "unreliable", 2)
func _wizard_states(_states: PackedByteArray) -> void:
	pass


@rpc("any_peer", "call_remote", "unreliable", 3)
func _submit_voice(packet: PackedByteArray) -> void:
	var speaker: int = multiplayer.get_remote_sender_id()
	for peer: int in multiplayer.get_peers():
		if peer != speaker:
			_relay_voice.rpc_id(peer, speaker, packet)


@rpc("authority", "call_remote", "unreliable", 3)
func _relay_voice(_speaker: int, _packet: PackedByteArray) -> void:
	pass


@rpc("any_peer", "call_remote", "unreliable", 4)
func _ping(number: int, sent_usec: int) -> void:
	var peer: int = multiplayer.get_remote_sender_id()
	_host_ping_counts[peer] = _host_ping_counts.get(peer, 0) + 1
	_pong.rpc_id(peer, number, sent_usec, _host_ping_counts[peer])


@rpc("authority", "call_remote", "unreliable", 4)
func _pong(number: int, sent_usec: int, host_count: int) -> void:
	rtts_ms.append((Time.get_ticks_usec() - sent_usec) / 1000.0)
	newest_ping_answered = maxi(newest_ping_answered, number)
	pings_seen_by_host = maxi(pings_seen_by_host, host_count)
