class_name SteamRouteLog
extends RefCounted
## Writes the player's Steam connections in the game's log: who is on the other
## end, whether Valve's relay is in between, the delay, how much arrives, and why a
## connection ended. The screen shows none of it, and it is what a test with friends
## has to bring back (docs/TESTE_COM_AMIGOS.md).

const EVERY_SEC: float = 10.0

## Person on the other end of each open connection.
var _open: Dictionary[int, int] = {}


func _init() -> void:
	Steam.network_connection_status_changed.connect(_on_connection_changed)
	_write_later()


## What Steam's getConnectionInfo and getConnectionRealTimeStatus say of one connection.
static func route(info: Dictionary, status: Dictionary) -> String:
	var relayed: bool = int(info["info_flags"]) & Steam.NETWORKING_CONNECTION_INFO_FLAG_RELAYED != 0
	var arriving: float = status["local_quality"]
	return "%s, ping %d ms, chega %s" % [ # untranslated: log
		"pelo relay %s" % _place(info["pop_relay"]) if relayed else "SEM RELAY", status["ping"], # untranslated: log
		"%d%%" % roundi(arriving * 100.0) if arriving >= 0.0 else "ainda sem medida"] # untranslated: log


func _on_connection_changed(handle: int, connection: Dictionary, _old_state: int) -> void:
	var person: int = connection["identity"]
	match connection["connection_state"]:
		Steam.CONNECTION_STATE_CONNECTED:
			_open[handle] = person
			_write(handle)
		Steam.CONNECTION_STATE_CLOSED_BY_PEER, Steam.CONNECTION_STATE_PROBLEM_DETECTED_LOCALLY:
			_open.erase(handle)
			_say(person, "acabou (%d): %s" % [connection["end_reason"], connection["end_debug"]])


func _write_later() -> void:
	(Engine.get_main_loop() as SceneTree).create_timer(EVERY_SEC).timeout.connect(_write_all)


func _write_all() -> void:
	for handle: int in _open.keys():
		_write(handle)
	_write_later()


func _write(handle: int) -> void:
	var info: Dictionary = Steam.getConnectionInfo(handle)
	if info.get("connection_state") != Steam.CONNECTION_STATE_CONNECTED:
		_open.erase(handle)
		return
	var measured: Dictionary = Steam.getConnectionRealTimeStatus(handle, 0, true)
	_say(_open[handle], route(info, measured["connection_status"]))


func _say(person: int, what: String) -> void:
	print("Steam %s: %s (%d) %s" % [Time.get_time_string_from_system(),
			Steam.getFriendPersonaName(person), person, what])


## Steam packs a relay's code, such as "iad", into an integer. The fourth letter,
## which only some have, goes in the highest byte (GetSteamNetworkingLocationPOPStringFromID).
static func _place(code: int) -> String:
	return PackedByteArray([code >> 16, code >> 8, code, code >> 24]).get_string_from_ascii()
