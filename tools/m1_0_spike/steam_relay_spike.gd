extends SceneTree
## M1.0 probe: two processes meet through Valve's relay with test app 480 and
## anonymous server sessions, direct paths off, and exchange snapshot-sized
## messages. Arguments after "--": role=host|client id_file=FILE out=FILE
## [seconds=N] [offline=yes]. The host writes its Steam id to id_file and the
## client reads it. offline=yes uses plain loopback, to test this script itself.

const ICE_ENABLE: int = 104
const IP_ALLOW_WITHOUT_AUTH: int = 23
const RELAY_READY: int = 100
const RELAYED_FLAG: int = 16
const CONNECTING: int = 1
const CONNECTED: int = 3
const OFFLINE_ADDRESS: String = "127.0.0.1:27100"

const MESSAGE_BYTES: int = 64
## Packets per second the host sends each client with every wizard talking.
const MESSAGES_PER_S: float = 210.0
const PING_EVERY: int = 7
enum Kind { DATA, PING, PONG }

var _steam: Object = Engine.get_singleton(&"SteamServer")
var _args: Dictionary[String, String] = {}
var _report: Dictionary[String, Variant] = {}
var _connection: int = 0
var _state: int = 0
var _sent: int = 0
var _received: int = 0
var _highest: int = -1
var _rtts_ms: PackedFloat64Array = []
var _steam_pings_ms: PackedFloat64Array = []
var _upload_kbit_s: PackedFloat64Array = []


func _initialize() -> void:
	for argument: String in OS.get_cmdline_user_args():
		_args[argument.get_slice("=", 0)] = argument.get_slice("=", 1)
	Engine.max_fps = 240
	process_frame.connect(func() -> void: _steam.call(&"run_callbacks"))
	_steam.connect(&"network_connection_status_changed", _on_status_changed)
	_run()


func _run() -> void:
	var is_host: bool = _args["role"] == "host"
	var offline: bool = _args.has("offline")
	var port: int = 27015 if is_host else 27025
	_report["role"] = _args["role"]
	_report["init"] = _steam.call(&"serverInitEx", "0.0.0.0", port, port + 1, 1, "1.0")
	if offline:
		_steam.call(&"setGlobalConfigValueInt32", IP_ALLOW_WITHOUT_AUTH, 2)
	else:
		_report["direct_paths_off"] = _steam.call(&"setGlobalConfigValueInt32", ICE_ENABLE, 0)
		_steam.call(&"logOnAnonymous")
		_report["logged_on"] = await _wait(func() -> bool: return _steam.call(&"loggedOn"), 30.0)
		_steam.call(&"initRelayNetworkAccess")
		await _wait(func() -> bool: return _steam.call(&"getRelayNetworkStatus") == RELAY_READY, 30.0)
		_report["relay_network_status"] = _steam.call(&"getRelayNetworkStatus")
	if is_host:
		if offline:
			_steam.call(&"createListenSocketIP", OFFLINE_ADDRESS, {})
		else:
			_steam.call(&"createListenSocketP2P", 0, {})
		FileAccess.open(_args["id_file"], FileAccess.WRITE).store_string(str(_steam.call(&"getSteamID")))
	elif offline:
		_connection = _steam.call(&"connectByIPAddress", OFFLINE_ADDRESS, {})
	else:
		var host_id: int = FileAccess.get_file_as_string(_args["id_file"]).to_int()
		_connection = _steam.call(&"connectP2P", host_id, 0, {})
	_report["connected"] = await _wait(func() -> bool: return _state == CONNECTED, 300.0 if is_host else 40.0)
	if _report["connected"]:
		await _exchange(float(_args.get("seconds", "60")))
	_report["end"] = (_steam.call(&"getConnectionInfo", _connection) as Dictionary).get("end_debug", "")
	_steam.call(&"closeConnection", _connection, 0, "done", true)
	await _wait(func() -> bool: return false, 1.0)
	FileAccess.open(_args["out"], FileAccess.WRITE).store_string(JSON.stringify(_report, "  ") + "\n")
	_steam.call(&"serverShutdown")
	quit(0 if _report["connected"] else 3)


func _exchange(seconds: float) -> void:
	var info: Dictionary = _steam.call(&"getConnectionInfo", _connection)
	_report["relayed"] = (int(info["info_flags"]) & RELAYED_FLAG) != 0
	_report["relay_here"] = _place(info["pop_relay"])
	_report["relay_there"] = _place(info["remote_pop"])
	_report["description"] = info["debug_description"]
	var start_usec: int = Time.get_ticks_usec()
	var elapsed: float = 0.0
	# The last second only receives, so nothing sent is still in flight.
	while _state == CONNECTED and elapsed < seconds + 1.0:
		elapsed = (Time.get_ticks_usec() - start_usec) / 1000000.0
		while elapsed < seconds and _sent < elapsed * MESSAGES_PER_S:
			_send(Kind.PING if _sent % PING_EVERY == 0 else Kind.DATA, _sent, Time.get_ticks_usec())
			_sent += 1
		_receive()
		if elapsed < seconds and _steam_pings_ms.size() < int(elapsed):
			var status: Dictionary = _steam.call(&"getConnectionRealTimeStatus", _connection, 0, true)
			_steam_pings_ms.append(status["connection_status"]["ping"])
			_upload_kbit_s.append(status["connection_status"]["bytes_out_per_second"] * 8.0 / 1000.0)
		await process_frame
	_report["seconds"] = minf(elapsed, seconds)
	_report["sent"] = _sent
	_report["received"] = _received
	_report["loss_in_pct"] = 100.0 * (1.0 - float(_received) / maxi(_highest + 1, 1))
	_report["rtt_ms"] = _spread(_rtts_ms)
	_report["steam_ping_ms"] = _spread(_steam_pings_ms)
	_report["upload_kbit_s"] = _spread(_upload_kbit_s)


func _send(kind: Kind, sequence: int, usec: int) -> void:
	var message: PackedByteArray = []
	message.resize(MESSAGE_BYTES)
	message.encode_u8(0, kind)
	message.encode_u32(1, sequence)
	message.encode_s64(5, usec)
	_steam.call(&"sendMessageToConnection", _connection, message, 1)


func _receive() -> void:
	for received: Dictionary in _steam.call(&"receiveMessagesOnConnection", _connection, 256):
		var message: PackedByteArray = received["payload"]
		var sequence: int = message.decode_u32(1)
		if message.decode_u8(0) == Kind.PONG:
			_rtts_ms.append((Time.get_ticks_usec() - message.decode_s64(5)) / 1000.0)
			continue
		_received += 1
		_highest = maxi(_highest, sequence)
		if message.decode_u8(0) == Kind.PING:
			_send(Kind.PONG, sequence, message.decode_s64(5))


func _on_status_changed(handle: int, connection: Dictionary, _old_state: int) -> void:
	print("connection %d state %d %s" % [handle, connection["connection_state"], connection["end_debug"]])
	if connection["connection_state"] == CONNECTING and connection["listen_socket"] != 0:
		_connection = handle
		_steam.call(&"acceptConnection", handle)
	if handle == _connection:
		_state = connection["connection_state"]


func _wait(condition: Callable, seconds: float) -> bool:
	var deadline: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while not condition.call():
		if Time.get_ticks_msec() > deadline:
			return false
		await process_frame
	return true


## Steam packs a relay location's code into an integer, one letter per byte.
func _place(code: int) -> String:
	var letters: String = ""
	for shift: int in [24, 16, 8, 0]:
		if (code >> shift) & 0xFF:
			letters += char((code >> shift) & 0xFF)
	return letters


func _spread(values: PackedFloat64Array) -> Dictionary[String, float]:
	if values.is_empty():
		return {}
	values.sort()
	return {"p50": values[values.size() / 2], "p95": values[int(values.size() * 0.95)],
			"max": values[values.size() - 1]}
