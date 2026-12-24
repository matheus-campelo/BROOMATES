class_name EnetTransport
extends NetworkTransport
## ENet over the local network. The room address is the host's own IP.

const DEFAULT_PORT: int = 7777

var _port: int


func _init(port: int = DEFAULT_PORT) -> void:
	_port = port
	# ENet alone takes about 31 s to give up on an address where nobody answers.
	join_timeout_sec = 6.0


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
	(peer as ENetMultiplayerPeer).get_peer(peer_id).throttle_configure(
			1, ENetPacketPeer.PACKET_THROTTLE_SCALE, 0)


func guest_address(_peer: MultiplayerPeer, _peer_id: int) -> String:
	return ""


func meet_guests(_peer: MultiplayerPeer, _guests: Dictionary[int, String]) -> void:
	pass


func check_guest(_peer: MultiplayerPeer, _peer_id: int) -> void:
	pass


## MultiplayerPeer.disconnect_peer throws away what is still queued, so a guest
## would never read why it was refused.
func drop_connection(peer: MultiplayerPeer, peer_id: int) -> void:
	(peer as ENetMultiplayerPeer).get_peer(peer_id).peer_disconnect_later()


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
