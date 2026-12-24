extends RefCounted
## ENet drops unreliable packets on its own when round trip varies, up to nine
## in ten. Deceleration 0 stops that, but a connection can still start throttled
## and only recovers on a round trip under the lowest of the last interval: with
## 5000 ms that took up to 7 s, with 1 ms under 3 s.


## For the host only: ENet sends the setting to the other end as well.
static func stop(api: MultiplayerAPI) -> void:
	api.peer_connected.connect(func(id: int) -> void:
		(api.multiplayer_peer as ENetMultiplayerPeer).get_peer(id).throttle_configure(
				1, ENetPacketPeer.PACKET_THROTTLE_SCALE, 0))


## True once no link of this end is dropping packets by itself.
static func is_open(api: MultiplayerAPI) -> bool:
	for peer: ENetPacketPeer in (api.multiplayer_peer as ENetMultiplayerPeer).host.get_peers():
		if peer.get_statistic(ENetPacketPeer.PEER_PACKET_THROTTLE) < ENetPacketPeer.PACKET_THROTTLE_SCALE:
			return false
	return true
