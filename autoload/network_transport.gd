@abstract
class_name NetworkTransport
extends RefCounted
## What NetworkManager needs from a connection layer: Steam between homes, ENet
## on a local network. Gameplay and screens never see which one is in use.
##
## Friends reach a room in one of two ways: by typing one of room_addresses(),
## or, where uses_invites() is true, by accepting an invite.

## The player accepted an invite to the room at `address`.
signal invite_accepted(address: String)

## How long a join may stay unanswered before NetworkManager gives up.
var join_timeout_sec: float


## A peer already listening for `max_guests` connections, or null when the
## room cannot be opened.
@abstract func open_room(max_guests: int) -> MultiplayerPeer


@abstract func is_valid_address(address: String) -> bool


## A peer already connecting to the room, or null when it cannot even start.
@abstract func connect_to_room(address: String) -> MultiplayerPeer


## Host only, once per connection, before anything is sent on it.
@abstract func tune_connection(peer: MultiplayerPeer, peer_id: int) -> void


## Host only. How the other guests reach this one without going through the
## host, empty where the host passes everything on.
@abstract func guest_address(peer: MultiplayerPeer, peer_id: int) -> String


## Whenever the host tells a guest who is in the room: peer id to guest_address(),
## the player's own included. Nobody once the room ends.
@abstract func meet_guests(peer: MultiplayerPeer, guests: Dictionary[int, String]) -> void


## Guest only, for each connection that opens.
@abstract func check_guest(peer: MultiplayerPeer, peer_id: int) -> void


## Whatever was already sent to this player still arrives.
@abstract func drop_connection(peer: MultiplayerPeer, peer_id: int) -> void


## What a friend types to reach a room opened here, best guess first.
@abstract func room_addresses() -> PackedStringArray


@abstract func uses_invites() -> bool


## Friends who can get an invite now: id to name, in the order to show them.
@abstract func online_friends() -> Dictionary[int, String]


## Asks a friend into the room this player is in. False when it was not sent.
@abstract func invite(friend_id: int) -> bool


## Whether friends may enter the current room by themselves, without an invite.
@abstract func share_room(shared: bool) -> void
