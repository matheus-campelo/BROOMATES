extends Node
## M1.0 probe: carries a microphone from one process to a 3D speaker in another
## with two-voip. Arguments after "--": role=host|talker|listener listener=host|client
## distance=METRES buffer=SECONDS [lead=SECONDS]
## [voice=off] [copies=N]. Runs until killed.

const EnetThrottle: GDScript = preload("res://tools/m1_0_spike/enet_throttle.gd")
const PORT: int = 7778
const OPUS_RATE: int = 48000
const OPUS_FRAME_MS: int = 20
const BITRATE: int = 12000
const WEBRTC_CONDITIONER: int = 1
const EXPECTED_LOSS_PCT: int = 5
const OPENING_COPIES: int = 3
const VOICE_UNIT_SIZE: float = 6.0
const VOICE_MAX_DISTANCE: float = 40.0

var _args: Dictionary[String, String] = {}
var _speaker: Node
var _opening: Array[PackedByteArray] = []
var _copies_left: int = 0
var _controls_heard: Dictionary[PackedByteArray, bool] = {}


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		_args[argument.get_slice("=", 0)] = argument.get_slice("=", 1)
	Engine.max_fps = 60
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	if _args["role"] == "host":
		assert(peer.create_server(PORT) == OK)
		EnetThrottle.stop(multiplayer)
	else:
		assert(peer.create_client("127.0.0.1", PORT) == OK)
	multiplayer.multiplayer_peer = peer
	if _args["role"] == "listener" or (_args["role"] == "host" and _args["listener"] == "host"):
		_add_speaker()
	if _args["role"] == "talker" and _args.get("voice") != "off":
		multiplayer.connected_to_server.connect(_add_microphone)
	var links: int = 2 if _args["role"] == "host" and _args["listener"] == "client" else 1
	while multiplayer.get_peers().size() < links or not EnetThrottle.is_open(multiplayer):
		await get_tree().create_timer(0.1).timeout
	print("SPIKE READY")


func _add_microphone() -> void:
	var microphone: Node = (load("res://addons/twovoip/voiphelper/two_voip_mic.tscn") as PackedScene).instantiate()
	# The receiver counts the speech kept from before voice detection as network
	# delay, so any lead here delays the whole sentence by the same amount.
	microphone.set(&"lead_time", float(_args.get("lead", "0")))
	add_child(microphone)
	microphone.connect(&"transmit_audio_packet", _send)
	microphone.call(&"init_voip_mic", false, null, null, null, null, null, null, null, null)
	microphone.call(&"set_opus_values", OPUS_RATE, OPUS_FRAME_MS, 1, BITRATE, 5, true, EXPECTED_LOSS_PCT, WEBRTC_CONDITIONER)


## A sentence opens with a start packet and its first sound. The listener stays
## silent while either is missing and loses the sentence after 64 packets; a
## reliable resend took 0.4 to 1.5 s. So the next packets each carry a copy.
func _send(packet: PackedByteArray) -> void:
	if _is_control(packet):
		_opening = [packet]
		_copies_left = int(_args.get("copies", str(OPENING_COPIES)))
		_control_to_host.rpc_id(1, packet)
		return
	_voice_to_host.rpc_id(1, packet)
	if _opening.size() == 1:
		_opening.append(packet)
	elif _copies_left > 0:
		_copies_left -= 1
		for copy: PackedByteArray in _opening:
			_voice_to_host.rpc_id(1, copy)


func _is_control(packet: PackedByteArray) -> bool:
	return packet.size() > 1 and packet[0] == 0x5B and packet[1] == 0x22


func _add_speaker() -> void:
	var camera: Camera3D = Camera3D.new()
	add_child(camera)
	camera.make_current()
	var player: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	player.position = Vector3(0.0, 0.0, -float(_args["distance"]))
	player.unit_size = VOICE_UNIT_SIZE
	player.max_distance = VOICE_MAX_DISTANCE
	player.bus = &"Voice"
	add_child(player)
	_speaker = (load("res://addons/twovoip/voiphelper/two_voip_speaker.tscn") as PackedScene).instantiate()
	_speaker.set(&"audio_buffer_lag_time_target", float(_args["buffer"]))
	player.add_child(_speaker)


func _hear(packet: PackedByteArray) -> void:
	if _is_control(packet):
		if _controls_heard.has(packet):
			return
		_controls_heard[packet] = true
	_speaker.call(&"receive_audio_packet", packet)


@rpc("any_peer", "call_remote", "unreliable")
func _voice_to_host(packet: PackedByteArray) -> void:
	_deliver(packet, _voice_to_client)


@rpc("any_peer", "call_remote", "reliable")
func _control_to_host(packet: PackedByteArray) -> void:
	_deliver(packet, _control_to_client)


func _deliver(packet: PackedByteArray, relay: Callable) -> void:
	if _args["listener"] == "host":
		_hear(packet)
		return
	for peer: int in multiplayer.get_peers():
		if peer != multiplayer.get_remote_sender_id():
			relay.rpc_id(peer, packet)


@rpc("authority", "call_remote", "unreliable")
func _voice_to_client(packet: PackedByteArray) -> void:
	if _speaker != null:
		_hear(packet)


@rpc("authority", "call_remote", "reliable")
func _control_to_client(packet: PackedByteArray) -> void:
	_voice_to_client(packet)
