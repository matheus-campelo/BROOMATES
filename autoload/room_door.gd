class_name RoomDoor
extends RefCounted
## The first words between two games, before anyone is in a room, and the host's last
## ones. The guest shows its version and who it is, and the host lets it in or says
## which version it runs.
## Different versions may not have the same RPCs, so these words cannot be one: they
## go through SceneMultiplayer's authentication, and never change (CONTRACTS 7).

## On the guest: the host runs another version, now in host_version.
signal refused
## On the guest: the connection ended before the host let it in.
signal unanswered

const HOST_ID: int = MultiplayerPeer.TARGET_PEER_SERVER

var transport: NetworkTransport = null
var version: String = str(ProjectSettings.get_setting("application/config/version"))
var host_version: String = ""

var _api: SceneMultiplayer
## On the host: who each guest is, from when it knocks until it is in.
var _people: Dictionary[int, String] = {}


func watch(api: SceneMultiplayer) -> void:
	_api = api
	_api.peer_authenticating.connect(_meet)
	_api.peer_authentication_failed.connect(_give_up)
	# A guest is done here once it is in: the other guests may then call it, and
	# the host has already met them.
	_api.connected_to_server.connect(_api.set.bind(&"auth_callback", Callable()))
	guard()


## Whoever connects from now on is met here first.
func guard() -> void:
	_api.auth_callback = _hear


## Asked once for each guest that gets in.
func take_person(peer_id: int) -> String:
	var person: String = _people[peer_id]
	_people.erase(peer_id)
	return person


## Host only, when the room ends: gets what `send` sends to every guest.
func say_goodbye(send: Callable) -> void:
	var peer: MultiplayerPeer = _api.multiplayer_peer
	var is_up: bool = peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED
	if is_up and not _api.get_peers().is_empty():
		transport.say_goodbye(peer, _api.get_peers(), send)


func _meet(peer_id: int) -> void:
	if not _api.is_server() and peer_id != HOST_ID:
		# The host has told this guest about us and its yes to us is still on the
		# way. The guest calls again after losing the connection.
		transport.drop_connection(_api.multiplayer_peer, peer_id)
		return
	_api.auth_timeout = transport.join_timeout_sec
	transport.tune_connection(_api.multiplayer_peer, peer_id)
	if peer_id == HOST_ID:
		_say(HOST_ID, {"version": version, "credential": transport.credential()})
		_api.complete_auth(HOST_ID)


func _hear(peer_id: int, words: PackedByteArray) -> void:
	var json: JSON = JSON.new()
	json.parse(words.get_string_from_utf8())
	var said: Dictionary = json.data if json.data is Dictionary else {}
	var their_version: String = str(said.get("version"))
	if peer_id == HOST_ID:
		host_version = their_version
		refused.emit()
	elif their_version == version:
		_people[peer_id] = transport.person_of(
				_api.multiplayer_peer, peer_id, str(said.get("credential")))
		_api.complete_auth(peer_id)
	else:
		_say(peer_id, {"version": version})
		transport.drop_connection(_api.multiplayer_peer, peer_id)


func _say(peer_id: int, words: Dictionary) -> void:
	_api.send_auth(peer_id, JSON.stringify(words).to_utf8_buffer())


func _give_up(peer_id: int) -> void:
	_people.erase(peer_id)
	if peer_id == HOST_ID:
		unanswered.emit()
