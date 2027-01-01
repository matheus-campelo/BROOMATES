extends RoomCheck # seconds: 19 # green: ^GUESTS SUMMARY: [1-9][0-9]* passed, 0 failed
## Guests reach each other without the host in between, and nobody else gets in.
## Steam is not here: rooms run over ENet, and the games of this process call each
## other through a stand-in for Steam's calls. That the real ones go through the
## relay is only proved with real accounts (docs/CONTRACTS.md 7.1).
## Intent: docs/CONTRACTS.md 7.1 "Voz: deve ir direto de um jogador para o outro,
## nunca repassada pelo host", and only who is in the room may connect.
## Run: godot --headless --path . --script res://tests/steam_guests_check.gd

const LOST: int = Steam.CONNECTION_STATE_PROBLEM_DETECTED_LOCALLY
## Longer than it takes to call again and be answered.
const SETTLED_SEC: float = SteamTransport.CALL_AGAIN_SEC + 0.5


class SteamOverLan extends SteamTransport:
	static var online: Array[SteamOverLan] = []

	var person: String = "7656119796026573%d" % online.size()
	var api: MultiplayerAPI
	var links: Dictionary[int, SteamOverLan] = {}
	var called: Array[String] = []
	## How many of the next calls Steam refuses to make.
	var refusals: int = 0
	## Someone who never ends a connection by themselves, as our own game would.
	var clings: bool = false
	var _lan: EnetTransport

	func _init(game: MultiplayerAPI, port: int) -> void:
		super()
		api = game
		_lan = EnetTransport.new(port)
		online.append(self)

	func open_room(max_guests: int) -> MultiplayerPeer:
		return _lan.open_room(max_guests)

	func is_valid_address(address: String) -> bool:
		return _lan.is_valid_address(address)

	func connect_to_room(address: String) -> MultiplayerPeer:
		return _lan.connect_to_room(address)

	func share_room(_shared: bool) -> void:
		pass

	func person_of(_peer: MultiplayerPeer, peer_id: int, _shown: String) -> String:
		if links.has(peer_id):
			return links[peer_id].person
		for someone: SteamOverLan in online:
			if api.is_server() and someone.api.get_unique_id() == peer_id:
				return someone.person
		return ""

	func drop_connection(peer: MultiplayerPeer, peer_id: int) -> void:
		if not links.has(peer_id):
			if api.is_server():
				_lan.drop_connection(peer, peer_id)
		elif not clings:
			var other: SteamOverLan = links[peer_id]
			lose(other)
			other.lose(self)
			other._on_connection_changed(0, ended(self, Steam.CONNECTION_STATE_CLOSED_BY_PEER), 0)

	## Steam allows one connection between two people and refuses to make another.
	func _dial(_peer: MultiplayerPeer, address: String) -> Error:
		called.append(address)
		if refusals > 0:
			refusals -= 1
			return ERR_CANT_CREATE
		for someone: SteamOverLan in online:
			if someone.person == address:
				if links.values().has(someone):
					return ERR_CANT_CREATE
				ring(someone, api.get_unique_id())
		return OK

	## GodotSteam answers whoever calls and believes the peer id they claim.
	func ring(other: SteamOverLan, claimed: int) -> void:
		var answers_as: int = other.api.get_unique_id()
		links[answers_as] = other
		other.links[claimed] = self
		other.api.multiplayer_peer.peer_connected.emit(claimed)
		if links.has(answers_as):
			api.multiplayer_peer.peer_connected.emit(answers_as)

	func lose(other: SteamOverLan) -> void:
		var peer_id: int = links.find_key(other)
		links.erase(peer_id)
		api.multiplayer_peer.peer_disconnected.emit(peer_id)

	static func ended(other: SteamOverLan, how: int) -> Dictionary:
		return {"identity": other.person.to_int(), "connection_state": how}


func _run() -> void:
	await _four_players_reach_each_other()
	await _a_lost_link_comes_back()
	await _only_the_room_gets_in()
	await _whoever_leaves_is_let_go()
	_finish("GUESTS")


func _four_players_reach_each_other() -> void:
	var games: Array[NetworkManagerNode] = await _linked_room(3)
	var both_ways: Array[String] = []
	for guest: NetworkManagerNode in games.slice(1):
		_equal(_reached(guest), _everyone_but(guest, games), "guest %d reaches everyone" % games.find(guest))
		for other: NetworkManagerNode in games.slice(1):
			if _calls(guest, other) > 0 and _calls(other, guest) > 0:
				both_ways.append(_steam(guest).person)
	_equal(both_ways, [] as Array[String], "of two guests only one calls")
	var fifth: NetworkManagerNode = _steam_game()
	fifth.join_room(LOCALHOST)
	await _until(func() -> bool: return fifth.last_error == &"room_full")
	_equal([fifth.last_error, _steam(fifth).called.size(), _steam(fifth).links.size()],
			[&"room_full", 0, 0], "whoever does not fit is told of nobody")
	games.append(fifth)
	_close_games(games)


func _a_lost_link_comes_back() -> void:
	var games: Array[NetworkManagerNode] = await _linked_room(2)
	_steam(games[1]).refusals = 1
	_lose_link(games)
	_equal([_reached(games[1]), _reached(games[2])], [[1], [1]], "the link between two guests is lost")
	await _until(_all_linked.bind(games))
	_equal([_reached(games[1]), _reached(games[2])],
			[_everyone_but(games[1], games), _everyone_but(games[2], games)], "and comes back by itself, even when Steam refuses the first call")
	_steam(games[1]).refusals = 1
	_lose_link(games)
	var calls: int = _calls(games[1], games[2]) + 1
	await _until(func() -> bool: return _calls(games[1], games[2]) == calls)
	_steam(games[1]).ring(_steam(games[2]), _id(games[1]))
	await create_timer(SETTLED_SEC).timeout
	_equal([_calls(games[1], games[2]) - calls, _all_linked(games)], [0, true],
			"an earlier call that connects late ends the new ones")
	_close_games(games)


func _only_the_room_gets_in() -> void:
	var games: Array[NetworkManagerNode] = await _linked_room(2)
	var caller: NetworkManagerNode = games[1]
	var guest: NetworkManagerNode = games[2]
	var stranger: NetworkManagerNode = _steam_game()
	_steam(stranger).clings = true
	_steam(stranger).ring(_steam(guest), 77)
	_equal(_reached(guest), _everyone_but(guest, games), "a stranger who calls a guest is turned away")
	var peer: MultiplayerPeer = guest.multiplayer.multiplayer_peer
	_steam(guest).meet_guests(peer, {})
	var calls: int = _calls(caller, guest)
	await _until(func() -> bool: return _calls(caller, guest) > calls)
	_equal([_calls(caller, guest) - calls, _reached(guest)], [1, [1]],
			"and so is a guest who calls before the host announces them")
	_steam(guest).meet_guests(peer, {_id(caller): _steam(caller).person})
	_steam(stranger).ring(_steam(guest), _id(caller))
	_equal(_reached(guest), [1], "and a stranger under the peer id of that guest")
	await _until(_all_linked.bind(games))
	_equal(_reached(guest), _everyone_but(guest, games), "the announced guest calls again and gets in")
	games.append(stranger)
	_close_games(games)


func _whoever_leaves_is_let_go() -> void:
	var games: Array[NetworkManagerNode] = await _linked_room(2)
	var calls: int = _calls(games[1], games[2])
	games[2].leave_room()
	await create_timer(SETTLED_SEC).timeout
	_equal([_reached(games[1]), _calls(games[1], games[2]) - calls], [[1], 0], "a guest who left is not called again")
	_close_games(games)
	games = await _linked_room(2)
	_steam(games[2]).clings = true
	games[2].leave_room()
	await _until(func() -> bool: return _reached(games[1]) == [1])
	_equal(_reached(games[1]), [1], "nor keeps a link that they do not end")
	_close_games(games)
	games = await _linked_room(2)
	calls = _calls(games[1], games[2])
	_lose_link(games)
	games[1].leave_room()
	await create_timer(SETTLED_SEC).timeout
	_equal(_calls(games[1], games[2]) - calls, 0, "and who left calls nobody")
	_close_games(games)


## A room where the guests are linked: the host, then who calls, then who is called.
func _linked_room(guests: int) -> Array[NetworkManagerNode]:
	var games: Array[NetworkManagerNode] = []
	for index: int in guests + 1:
		games.append(_steam_game())
	await _gather(games)
	await _until(_all_linked.bind(games))
	games.sort_custom(func(a: NetworkManagerNode, b: NetworkManagerNode) -> bool: return _id(a) < _id(b))
	return games


func _steam_game() -> NetworkManagerNode:
	var game: NetworkManagerNode = _new_game(_port)
	(game.multiplayer as SceneMultiplayer).server_relay = false
	game.transport = SteamOverLan.new(game.multiplayer, _port)
	return game


func _close_games(games: Array[NetworkManagerNode]) -> void:
	super(games)
	for person: SteamOverLan in SteamOverLan.online:
		person.links.clear()
	SteamOverLan.online.clear()


## Steam tells both ends.
func _lose_link(games: Array[NetworkManagerNode]) -> void:
	_steam(games[1]).lose(_steam(games[2]))
	_steam(games[2]).lose(_steam(games[1]))
	for guest: NetworkManagerNode in games.slice(1):
		Steam.network_connection_status_changed.emit(0, SteamOverLan.ended(_steam(guest), LOST), 0)


func _all_linked(games: Array[NetworkManagerNode]) -> bool:
	return games.all(func(game: NetworkManagerNode) -> bool:
		return _reached(game) == _everyone_but(game, games))


## Who this game can send to right now.
func _reached(game: NetworkManagerNode) -> Array[int]:
	var ids: Array[int] = []
	ids.assign(game.multiplayer.get_peers())
	ids.sort()
	return ids


func _everyone_but(me: NetworkManagerNode, games: Array[NetworkManagerNode]) -> Array[int]:
	var ids: Array[int] = []
	for game: NetworkManagerNode in games:
		if game != me:
			ids.append(_id(game))
	ids.sort()
	return ids


func _calls(from: NetworkManagerNode, to: NetworkManagerNode) -> int:
	return _steam(from).called.count(_steam(to).person)


func _id(game: NetworkManagerNode) -> int:
	return game.multiplayer.get_unique_id()


func _steam(game: NetworkManagerNode) -> SteamOverLan:
	return game.transport as SteamOverLan
