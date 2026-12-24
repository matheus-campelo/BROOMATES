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

## The room this player is in or looking for, empty when there is none.
var _room: String = ""


func _init() -> void:
	# Steam gives up on a host that does not answer after 10 s, and the first
	# connection may also have to find the nearest relay.
	join_timeout_sec = 15.0
	Steam.join_game_requested.connect(_on_join_game_requested)
	if is_available():
		(Engine.get_main_loop() as SceneTree).process_frame.connect(Steam.run_callbacks)
		Steam.setGlobalConfigValueInt32(Steam.NETWORKING_CONFIG_P2P_TRANSPORT_ICE_ENABLE,
				Steam.NETWORKING_CONFIG_P2P_TRANSPORT_ICE_DISABLE)
		Steam.initRelayNetworkAccess()


## Steam is open on this computer, with someone signed in and connected.
static func is_available() -> bool:
	return (Steam.get_steam_init_result().get("status") == Steam.STEAM_API_INIT_RESULT_OK
			and Steam.loggedOn())


## Steam has no limit of its own: NetworkManager turns away whoever is too many.
func open_room(_max_guests: int) -> MultiplayerPeer:
	if not is_available():
		return null
	_room = str(Steam.getSteamID())
	var peer: SteamMultiplayerPeer = _new_peer()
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
	var peer: SteamMultiplayerPeer = _new_peer()
	return peer if peer.create_client(address.to_int()) == OK else null


func tune_connection(_peer: MultiplayerPeer, _peer_id: int) -> void:
	pass


## Without force, GodotSteam closes the connection only after sending the rest.
func drop_connection(peer: MultiplayerPeer, peer_id: int) -> void:
	peer.disconnect_peer(peer_id)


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


static func _comes_before(a: int, b: int) -> bool:
	if _has_game_open(a) != _has_game_open(b):
		return _has_game_open(a)
	return Steam.getFriendPersonaName(a).naturalnocasecmp_to(Steam.getFriendPersonaName(b)) < 0


static func _has_game_open(friend_id: int) -> bool:
	return Steam.getFriendGamePlayed(friend_id).get("id") == Steam.current_app_id


## The peer relays between guests through the host only when told to; ENet
## always does.
static func _new_peer() -> SteamMultiplayerPeer:
	var peer: SteamMultiplayerPeer = SteamMultiplayerPeer.new()
	peer.server_relay = true
	return peer
