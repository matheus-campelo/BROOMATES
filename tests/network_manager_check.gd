extends SceneTree
## Rooms over real ENet sockets on this computer, several NetworkManager in one
## process, each under its own multiplayer branch.
## Intent: docs/PROGRESS.md M1.1 "Pronto quando" and docs/CONTRACTS.md 5 and 7.1.
## Run: godot --headless --path . --script res://tests/network_manager_check.gd

## Not the game's port, so a game already open here does not break the check.
const TEST_PORT: int = 47770
const WAIT_SEC: float = 5.0
const LOCALHOST: String = "127.0.0.1"

var _passed: int = 0
var _failed: int = 0
var _games: int = 0
var _logs: Dictionary[NetworkManagerNode, Array] = {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await _client_enters_by_ip()
	await _client_leaving_keeps_the_room()
	await _fifth_player_is_told_the_room_is_full()
	await _host_leaving_ends_the_room_for_all()
	await _failed_joins_say_why()
	await _second_room_on_the_same_port_says_why()
	_addresses_are_ranked_for_a_home_network()
	print("NETWORK SUMMARY: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


## PROGRESS M1.1: "cliente entra por IP em LAN; sinais canonicos disparam".
func _client_enters_by_ip() -> void:
	var host: NetworkManagerNode = _new_game()
	host.create_room()
	var client: NetworkManagerNode = _new_game()
	client.join_room(" %s\n" % LOCALHOST)
	await _until(func() -> bool: return client.state == &"connected")
	var id: int = client.multiplayer.get_unique_id()
	_equal(_logs[host], ["state connecting", "state hosting", "seed %d" % host.world_seed,
			"in 1", "in %d" % id], "host signals, in order")
	_equal(_logs[client], ["state connecting", "state connected",
			"seed %d" % host.world_seed, "in 1", "in %d" % id], "client signals, in order")
	_equal([client.slot_of(1), client.slot_of(id)], [0, 1], "the client sees both slots")
	var link: ENetPacketPeer = (host.multiplayer.multiplayer_peer as ENetMultiplayerPeer).get_peer(id)
	_equal([link.get_statistic(ENetPacketPeer.PEER_PACKET_THROTTLE_INTERVAL),
			link.get_statistic(ENetPacketPeer.PEER_PACKET_THROTTLE_ACCELERATION),
			link.get_statistic(ENetPacketPeer.PEER_PACKET_THROTTLE_DECELERATION)],
			[1.0, 32.0, 0.0], "ENet throttle set by the host (CONTRACTS 7.1)")
	_close_games([client, host])


## PROGRESS M1.1: "desconexao de um cliente nao derruba o host".
func _client_leaving_keeps_the_room() -> void:
	var games: Array[NetworkManagerNode] = await _room_with(2)
	var host: NetworkManagerNode = games[0]
	var stays: NetworkManagerNode = games[2]
	var left_id: int = games[1].multiplayer.get_unique_id()
	var room_seed: int = host.world_seed
	games[1].leave_room()
	await _until(func() -> bool: return stays.slot_of(left_id) == -1)
	_equal(host.state, &"hosting", "the host stays in its room")
	_equal(_logs[host].back(), "out %d" % left_id, "the host hears who left")
	_equal(stays.state, &"connected", "the other client stays in the room")
	_equal(stays.slot_of(stays.multiplayer.get_unique_id()), 2, "nobody changes slot")
	games[1].join_room(LOCALHOST)
	await _until(func() -> bool: return stays.peer_at(1) != 0)
	_equal(host.peer_at(1), games[1].multiplayer.get_unique_id(), "a new player takes the free slot")
	_equal(games[1].world_seed, room_seed, "a late player gets the room's seed")
	_close_games(games)


## CONTRACTS 7: 2 to 4 players.
func _fifth_player_is_told_the_room_is_full() -> void:
	var games: Array[NetworkManagerNode] = await _room_with(3)
	var fifth: NetworkManagerNode = _new_game()
	fifth.join_room(LOCALHOST)
	await _until(func() -> bool: return fifth.state == &"offline")
	_equal(fifth.last_error, &"room_full", "the fifth player reads why")
	_equal(range(4).map(func(slot: int) -> bool: return games[0].peer_at(slot) != 0),
			[true, true, true, true], "the four players stay")
	await _until(func() -> bool: return games[0].multiplayer.get_peers().size() == 3)
	games[3].leave_room()
	await _until(func() -> bool: return games[0].peer_at(3) == 0)
	fifth.join_room(LOCALHOST)
	await _until(func() -> bool: return fifth.state == &"connected")
	_equal(fifth.state, &"connected", "and enters once there is a seat")
	games.append(fifth)
	_close_games(games)


## CONTRACTS 7: the host leaving ends the session for all with a clear reason.
func _host_leaving_ends_the_room_for_all() -> void:
	var games: Array[NetworkManagerNode] = await _room_with(1)
	var client: NetworkManagerNode = games[1]
	var id: int = client.multiplayer.get_unique_id()
	_logs[client].clear()
	games[0].leave_room()
	await _until(func() -> bool: return client.state == &"offline")
	_equal(_logs[client], ["out 1", "out %d" % id, "state offline"], "the client leaves the room")
	_equal(client.last_error, &"host_left", "the client reads why")
	_equal(games[0].last_error, &"", "the host chose to leave: no error")
	_close_games(games)


func _failed_joins_say_why() -> void:
	var game: NetworkManagerNode = _new_game()
	game.join_room("192.168.0")
	_equal([game.state, game.last_error], [&"offline", &"bad_address"], "incomplete address")
	game.join_timeout_sec = 0.3
	game.join_room(LOCALHOST)
	_equal(game.state, &"connecting", "trying an address where nobody hosts")
	await _until(func() -> bool: return game.state == &"offline")
	_equal(game.last_error, &"unreachable", "nobody answered")
	game.join_room(LOCALHOST)
	game.leave_room()
	_equal([game.state, game.last_error], [&"offline", &""], "the player cancels")
	_close_games([game])


func _second_room_on_the_same_port_says_why() -> void:
	var first: NetworkManagerNode = _new_game()
	first.create_room()
	var second: NetworkManagerNode = _new_game()
	second.create_room()
	_equal([second.state, second.last_error], [&"offline", &"cannot_host"], "port already taken")
	_close_games([second, first])


## The address on the lobby sign is what a friend types, so the first one has to
## be the home network. Readings of a Windows PC with WSL and a VPN, and Linux.
func _addresses_are_ranked_for_a_home_network() -> void:
	_equal(EnetTransport.rank_addresses(PackedStringArray([
			"fe80:0:0:0:5c1:b2a:9d11:77f0", "172.23.80.1", "100.101.7.9", "10.0.0.12",
			"192.168.56.1", "192.168.0.42", "127.0.0.1", "169.254.83.107", "172.217.28.14"])),
			PackedStringArray(["192.168.0.42", "10.0.0.12", "192.168.56.1", "172.23.80.1"]),
			"home network first, virtual adapters last, the rest out")


## A host and `guests` clients, all in the room.
func _room_with(guests: int) -> Array[NetworkManagerNode]:
	var games: Array[NetworkManagerNode] = [_new_game()]
	games[0].create_room()
	for slot: int in range(1, guests + 1):
		var guest: NetworkManagerNode = _new_game()
		games.append(guest)
		guest.join_room(LOCALHOST)
		await _until(func() -> bool: return guest.state == &"connected")
	await _until(func() -> bool: return games[1].peer_at(guests) != 0)
	return games


func _new_game() -> NetworkManagerNode:
	_games += 1
	var branch: Node = Node.new()
	branch.name = "Game%d" % _games
	root.add_child(branch)
	set_multiplayer(SceneMultiplayer.new(), branch.get_path())
	var manager: NetworkManagerNode = NetworkManagerNode.new()
	manager.name = &"NetworkManager"
	manager.transport = EnetTransport.new(TEST_PORT)
	branch.add_child(manager)
	var lines: Array[String] = []
	_logs[manager] = lines
	manager.connection_state_changed.connect(func(state: StringName) -> void:
		lines.append("state %s" % state))
	manager.seed_synced.connect(func(world_seed: int) -> void: lines.append("seed %d" % world_seed))
	manager.peer_connected_game.connect(func(id: int) -> void: lines.append("in %d" % id))
	manager.peer_disconnected_game.connect(func(id: int) -> void: lines.append("out %d" % id))
	return manager


func _close_games(games: Array[NetworkManagerNode]) -> void:
	for game: NetworkManagerNode in games:
		game.leave_room()
		_logs.erase(game)
		game.get_parent().free()


## Waits on the event, never on a fixed time: the limit only ends a broken run.
func _until(done: Callable) -> void:
	var limit: int = Time.get_ticks_msec() + int(WAIT_SEC * 1000.0)
	while not done.call() and Time.get_ticks_msec() < limit:
		await process_frame


func _equal(actual: Variant, expected: Variant, what: String) -> void:
	if actual == expected:
		_passed += 1
		print("PASS: ", what)
	else:
		_failed += 1
		printerr("FAIL: %s: expected %s, got %s" % [what, expected, actual])
