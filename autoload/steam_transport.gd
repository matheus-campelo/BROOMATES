class_name SteamTransport
extends NetworkTransport
## Rooms between homes. Everything goes through Steam's relay, so nobody opens a
## port and no player learns another's IP. The room address is the host's
## SteamID64; an invite and Join Game in the friends list both carry it back.
##
## Steam starts with the engine, by the `steam/` project settings: its overlay
## only attaches to a game that starts Steam before opening the window. Its
## events are read here, because the addon's own way prints an engine error on
## every run without a scene tree, such as CI's --check-only.

## Rich presence key that Steam reads to offer Join Game to friends.
const JOIN_KEY: String = "connect"
## Upper half of a personal SteamID64: public universe, individual, desktop.
const PERSON: int = 0x01100001
## A guest who leaves ends the connections to the others before they hear it from
## the host, so whoever loses one waits before calling again.
const CALL_AGAIN_SEC: float = 1.0
## Steam sends from this process, which may be about to end.
const GOODBYE_MSEC: int = 100

## The room this player is in or looking for, empty when there is none.
var _room: String = ""
## Guests of that room by peer id, and the connection that reaches them. Only a
## guest has them.
var _guests: Dictionary[int, String] = {}
var _peer: MultiplayerPeer
var _route_log: SteamRouteLog


func _init() -> void:
	# Steam gives up on a host that does not answer after 10 s, and the first
	# connection may also have to find the nearest relay.
	join_timeout_sec = 15.0
	Steam.join_game_requested.connect(_on_join_game_requested)
	Steam.network_connection_status_changed.connect(_on_connection_changed)
	if is_available():
		(Engine.get_main_loop() as SceneTree).process_frame.connect(Steam.run_callbacks)
		Steam.setGlobalConfigValueInt32(Steam.NETWORKING_CONFIG_P2P_TRANSPORT_ICE_ENABLE,
				Steam.NETWORKING_CONFIG_P2P_TRANSPORT_ICE_DISABLE)
		Steam.initRelayNetworkAccess()
		_route_log = SteamRouteLog.new()


## Steam is open on this computer, with someone signed in and connected.
static func is_available() -> bool:
	return (Steam.get_steam_init_result().get("status") == Steam.STEAM_API_INIT_RESULT_OK
			and Steam.loggedOn())


## Steam has no limit of its own: NetworkManager turns away whoever is too many.
func open_room(_max_guests: int) -> MultiplayerPeer:
	if not is_available():
		return null
	_room = str(Steam.getSteamID())
	var peer: SteamMultiplayerPeer = SteamMultiplayerPeer.new()
	return peer if peer.create_host() == OK else null


## SteamID64 of a person: the upper half is the same for everyone and the lower
## half is the account number. The test app is shared with every developer, so an
## invite can come from someone else's game.
func is_valid_address(address: String) -> bool:
	return address.length() == 17 and address.is_valid_int() and address.to_int() >> 32 == PERSON


func connect_to_room(address: String) -> MultiplayerPeer:
	_room = address
	if not is_available():
		return null
	var peer: SteamMultiplayerPeer = SteamMultiplayerPeer.new()
	return peer if peer.create_client(address.to_int()) == OK else null


func tune_connection(_peer: MultiplayerPeer, _peer_id: int) -> void:
	pass


func credential() -> String:
	return ""


## Steam itself says who is on the other end.
func person_of(peer: MultiplayerPeer, peer_id: int, _shown: String) -> String:
	return str((peer as SteamMultiplayerPeer).get_steam_id_for_peer_id(peer_id))


## Guests talk straight to each other, still through the relay: a voice that goes
## through the host arrives too late (CONTRACTS 7.1).
func meet_guests(peer: MultiplayerPeer, guests: Dictionary[int, String]) -> void:
	var known: Dictionary[int, String] = _guests
	_guests = guests
	_peer = peer
	for peer_id: int in known:
		if not guests.has(peer_id):
			drop_connection(peer, peer_id)
	for peer_id: int in guests:
		if not known.has(peer_id):
			_call_guest(peer_id, guests[peer_id])


## GodotSteam accepts whoever calls and lets the caller pick any free peer id. The
## SteamID64 comes from Steam itself, so it has to be the one the host gave for that
## id. A guest who calls before the host announces them is turned away too, and
## calls again.
func check_guest(peer: MultiplayerPeer, peer_id: int) -> void:
	if (peer_id != MultiplayerPeer.TARGET_PEER_SERVER
			and _guests.get(peer_id, "") != person_of(peer, peer_id, "")):
		drop_connection(peer, peer_id)


## Without force, GodotSteam closes the connection only after sending the rest.
func drop_connection(peer: MultiplayerPeer, peer_id: int) -> void:
	peer.disconnect_peer(peer_id)


func cut_connection(peer: MultiplayerPeer, peer_id: int) -> void:
	peer.disconnect_peer(peer_id, true)


## Closing the peer would cut the connections at once. Nobody is told that the guests
## left: the room ends for everyone.
func say_goodbye(peer: MultiplayerPeer, guests: PackedInt32Array, send: Callable) -> void:
	send.call()
	peer.set_block_signals(true)
	for guest: int in guests:
		drop_connection(peer, guest)
	OS.delay_msec(GOODBYE_MSEC)


func room_addresses() -> PackedStringArray:
	return [str(Steam.getSteamID())]


func uses_invites() -> bool:
	return true


## Friends with the game open come first: they are the ones waiting.
func online_friends() -> Dictionary[int, String]:
	var ids: Array[int] = []
	for index: int in Steam.getFriendCount(Steam.FRIEND_FLAG_IMMEDIATE):
		var id: int = Steam.getFriendByIndex(index, Steam.FRIEND_FLAG_IMMEDIATE)
		if Steam.getFriendPersonaState(id) != Steam.PERSONA_STATE_OFFLINE:
			ids.append(id)
	ids.sort_custom(_comes_before)
	var friends: Dictionary[int, String] = {}
	for id: int in ids:
		friends[id] = Steam.getFriendPersonaName(id)
	return friends


func invite(friend_id: int) -> bool:
	return Steam.inviteUserToGame(friend_id, _room)


## Steam drops the key when its value is empty.
func share_room(shared: bool) -> void:
	if not shared:
		_room = ""
	Steam.setRichPresence(JOIN_KEY, _room)


## A guest can invite the host back: following it would close the host's room.
func _on_join_game_requested(_friend_id: int, address: String) -> void:
	if is_valid_address(address) and address != _room:
		invite_accepted.emit(address)


func _on_connection_changed(_handle: int, connection: Dictionary, _old_state: int) -> void:
	var address: String = str(connection["identity"])
	if (_guests.values().has(address) and connection["connection_state"] in
			[Steam.CONNECTION_STATE_CLOSED_BY_PEER, Steam.CONNECTION_STATE_PROBLEM_DETECTED_LOCALLY]):
		_call_again(_guests.find_key(address), address)


func _call_again(peer_id: int, address: String) -> void:
	(Engine.get_main_loop() as SceneTree).create_timer(CALL_AGAIN_SEC).timeout.connect(
			_call_guest.bind(peer_id, address))


## Only one of the two calls: when both do, GodotSteam can close the connection
## that Steam has just made out of the two calls. An earlier call that took long may
## have linked them by now, and Steam would then refuse every new one.
func _call_guest(peer_id: int, address: String) -> void:
	var wanted: bool = (_guests.get(peer_id, "") == address
			and person_of(_peer, peer_id, "") != address)
	if wanted and _peer.get_unique_id() < peer_id and _dial(_peer, address) != OK:
		_call_again(peer_id, address)


func _dial(peer: MultiplayerPeer, address: String) -> Error:
	return (peer as SteamMultiplayerPeer).add_peer(address.to_int())


static func _comes_before(a: int, b: int) -> bool:
	if _has_game_open(a) != _has_game_open(b):
		return _has_game_open(a)
	return Steam.getFriendPersonaName(a).naturalnocasecmp_to(Steam.getFriendPersonaName(b)) < 0


static func _has_game_open(friend_id: int) -> bool:
	return Steam.getFriendGamePlayed(friend_id).get("id") == Steam.current_app_id
