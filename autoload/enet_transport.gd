class_name EnetTransport
extends NetworkTransport
## ENet over the local network. The room address is the host's own IP.

const DEFAULT_PORT: int = 7777
## Silence from the other end that ends a connection. ENet only looks when it sends
## something again, so it notices in up to twice this; its own limit is 30 s.
const GIVES_UP_MSEC: int = 5000
## The goodbye may get lost and nobody sends it again, so it goes out this many times.
const GOODBYES: int = 5
const GOODBYE_GAP_MSEC: int = 10

var _port: int
var _credential: String
var _identity: LocalIdentity


## Without a credential, this computer's own (LocalIdentity).
func _init(port: int = DEFAULT_PORT, own_credential: String = "") -> void:
	_port = port
	_credential = own_credential
	# ENet alone takes about 31 s to give up on an address where nobody answers.
	join_timeout_sec = 6.0


static func is_requested() -> bool:
	return OS.get_cmdline_user_args().has("--lan")


func open_room(max_guests: int) -> MultiplayerPeer:
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	return peer if peer.create_server(_port, max_guests) == OK else null


func is_valid_address(address: String) -> bool:
	return address.is_valid_ip_address()


func connect_to_room(address: String) -> MultiplayerPeer:
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	return peer if peer.create_client(address, _port) == OK else null


## Without this ENet drops unreliable packets by itself whenever the round trip
## varies (CONTRACTS 7.1). ENet passes the setting on to the other end.
func tune_connection(peer: MultiplayerPeer, peer_id: int) -> void:
	var connection: ENetPacketPeer = (peer as ENetMultiplayerPeer).get_peer(peer_id)
	connection.throttle_configure(1, ENetPacketPeer.PACKET_THROTTLE_SCALE, 0)
	connection.set_timeout(0, GIVES_UP_MSEC, GIVES_UP_MSEC)


func credential() -> String:
	if _credential.is_empty():
		_identity = LocalIdentity.new()
		_credential = _identity.credential
	return _credential


## A guest who saw another's credential could enter a room as them, so the others
## only get to know its hash.
func person_of(_peer: MultiplayerPeer, _peer_id: int, shown: String) -> String:
	return shown.sha256_text()


func meet_guests(_peer: MultiplayerPeer, _guests: Dictionary[int, String]) -> void:
	pass


func check_guest(_peer: MultiplayerPeer, _peer_id: int) -> void:
	pass


## MultiplayerPeer.disconnect_peer throws away what is still queued, so a guest
## would never read why it was refused.
func drop_connection(peer: MultiplayerPeer, peer_id: int) -> void:
	(peer as ENetMultiplayerPeer).get_peer(peer_id).peer_disconnect_later()


## Godot would only find out on its next poll. Until then it still passes on what the
## other guests send there, such as their voice, and each packet prints an error.
func cut_connection(peer: MultiplayerPeer, peer_id: int) -> void:
	(peer as ENetMultiplayerPeer).get_peer(peer_id).peer_disconnect_now()
	peer.peer_disconnected.emit(peer_id)


## Closing tells the guests too, but once, and a guest that reads that first throws
## away what came with it: each connection is dropped without a word instead.
func say_goodbye(peer: MultiplayerPeer, guests: PackedInt32Array, send: Callable) -> void:
	var enet: ENetMultiplayerPeer = peer as ENetMultiplayerPeer
	for time: int in GOODBYES:
		send.call()
		enet.host.flush()
		OS.delay_msec(GOODBYE_GAP_MSEC)
	for guest: int in guests:
		enet.get_peer(guest).reset()


func room_addresses() -> PackedStringArray:
	return rank_addresses(IP.get_local_addresses())


func uses_invites() -> bool:
	return false


func online_friends() -> Dictionary[int, String]:
	return {}


func invite(_friend_id: int) -> bool:
	return false


func share_room(_shared: bool) -> void:
	pass


## Only private IPv4 reaches a computer on the same network. Home routers hand
## out 192.168 first, and an address ending in .1 is usually a virtual adapter
## (Docker, Hyper-V, VirtualBox), though it can be a real hotspot: last, not out.
static func rank_addresses(addresses: PackedStringArray) -> PackedStringArray:
	var ranked: PackedStringArray = []
	for virtual: bool in [false, true]:
		for prefix: String in ["192.168.", "10.", "172."]:
			for address: String in addresses:
				if (address.begins_with(prefix) and _is_private(address)
						and address.ends_with(".1") == virtual):
					ranked.append(address)
	return ranked


static func _is_private(address: String) -> bool:
	if not address.begins_with("172."):
		return true
	var second: int = address.get_slice(".", 1).to_int()
	return second >= 16 and second <= 31
