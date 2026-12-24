@abstract
class_name NetworkTransport
extends RefCounted
## What NetworkManager needs from a connection layer: ENet on a local network
## today, Steam later. Gameplay and screens never see a transport.


## A peer already listening for `max_guests` connections, or null when the
## room cannot be opened.
@abstract func open_room(max_guests: int) -> MultiplayerPeer


@abstract func is_valid_address(address: String) -> bool


## A peer already connecting to the room, or null when it cannot even start.
@abstract func connect_to_room(address: String) -> MultiplayerPeer


## Host only, once per connection, before anything is sent on it.
@abstract func tune_connection(peer: MultiplayerPeer, peer_id: int) -> void


## Host only. Whatever was already sent to this guest still arrives.
@abstract func drop_connection(peer: MultiplayerPeer, peer_id: int) -> void


## What a friend types to reach a room opened here, best guess first.
@abstract func room_addresses() -> PackedStringArray
