extends RoomCheck # seconds: 17 # green: ^REJOIN SUMMARY: [1-9][0-9]* passed, 0 failed
## Dropping out of a match and coming back, over real ENet sockets: several games in
## this process, where a crash is a game that stops answering.
## Intent: docs/PROGRESS.md M1.7 "cliente que cai volta para o assento dele na mesma
## noite usando identidade estavel [...] em <=60s; build de versao incompativel e
## recusada com mensagem clara; host que cai encerra a sessao com mensagem clara"; and
## M1.7 "soltar o assento de quem não voltou quando a noite acaba, no M2.1".
## Run: godot --headless --path . --script res://tests/rejoin_check.gd

const STALL_FRAMES: int = 5
const STALL_MSEC: int = 250

var _identity: String = "user://rejoin_check_%d.key" % OS.get_process_id()


func _run() -> void:
	await _who_drops_out_gets_the_slot_back()
	await _a_kept_slot_goes_to_nobody_else()
	await _a_new_night_frees_the_slot()
	await _another_version_is_told_which_one()
	await _a_crash_is_noticed_on_both_ends()
	_a_local_player_is_who_they_were()
	_finish("REJOIN")


## Ana's game crashes and is open again before anyone notices.
func _who_drops_out_gets_the_slot_back() -> void:
	var games: Array[NetworkManagerNode] = await _match_of(["host", "Ana", "Bia"])
	var host: NetworkManagerNode = games[0]
	var before: int = host.peer_at(1)
	_crash(games[1])
	_logs[host].clear()
	var back: NetworkManagerNode = _logged_game("Ana")
	back.join_room(LOCALHOST)
	await _until(func() -> bool: return host.peer_at(1) != before)
	var enet: ENetConnection = (host.multiplayer.multiplayer_peer as ENetMultiplayerPeer).host
	var open: Array = enet.get_peers().filter(func(end: ENetPacketPeer) -> bool: return end.is_active())
	_equal([host.multiplayer.get_peers().has(before), open.size()], [false, 2],
			"the dead connection is gone in the frame its player is back, for Godot and for ENet")
	await _until(func() -> bool: return back.playing)
	var now: int = back.multiplayer.get_unique_id()
	_equal([back.world_seed == host.world_seed, back.slot_of(now)], [true, 1],
			"who comes back is in the same match, on the same slot")
	_equal(_logs[host], ["out %d" % before, "in %d" % now], "the host sees the old game go and the new one come")
	await _until(func() -> bool: return games[2].peer_at(1) == now)
	_equal([games[2].peer_at(1), games[2].person_of(now)], [now, back.person_of(now)], "and so do the others")
	games.append(back)
	_close_games(games)


func _a_kept_slot_goes_to_nobody_else() -> void:
	var games: Array[NetworkManagerNode] = await _match_of(["host", "Ana", "Bia"])
	var host: NetworkManagerNode = games[0]
	games[1].leave_room()
	await _until(func() -> bool: return host.peer_at(1) == 0)
	for friend: String in ["Caio", "Duda"]:
		games.append(_logged_game(friend))
		games.back().join_room(LOCALHOST)
		await _until(func() -> bool: return games.back().state != &"connecting")
	_equal([host.peer_at(1), host.slot_of(games[3].multiplayer.get_unique_id()), games[4].last_error],
			[0, 3, &"room_full"], "during a match the slot of who left is kept from somebody new")
	games[1].join_room(LOCALHOST)
	await _until(func() -> bool: return host.peer_at(1) != 0)
	_equal(host.slot_of(games[1].multiplayer.get_unique_id()), 1, "and is there for them")
	_close_games(games)


## The quota is priced for who leaves for the first night (docs/GDD.md 6.2), and does not
## change when somebody drops out or comes in later.
func _a_new_night_frees_the_slot() -> void:
	var games: Array[NetworkManagerNode] = await _match_of(["host", "Ana", "Bia"])
	var host: NetworkManagerNode = games[0]
	var game: GameManagerNode = _add_night(host)
	var economy: EconomyManagerNode = _economy_of(game)
	_equal(economy.quota, 1150, "three players owe the quota of three")
	games[1].leave_room()
	await _until(func() -> bool: return host.peer_at(1) == 0)
	_equal(economy.quota, 900, "and two the quota of two, when one leaves before the first night")
	_end_night(game)
	for friend: String in ["Caio", "Ana"]:
		games.append(_logged_game(friend))
		games.back().join_room(LOCALHOST)
		await _until(func() -> bool: return games.back().playing)
	_equal(range(3, 5).map(func(index: int) -> int: return games[2].slot_of(games[index].multiplayer.get_unique_id())),
			[1, 3], "the next night the slot goes to who comes first, and the one who left gets another")
	_equal(economy.quota, 900, "the quota of the cycle stays")
	_close_games(games)


func _another_version_is_told_which_one() -> void:
	var host: NetworkManagerNode = _logged_game("host")
	host.create_room()
	_logs[host].clear()
	var old: NetworkManagerNode = _logged_game("Ana")
	old.door.version = "0.0.9"
	old.join_room(LOCALHOST)
	await _until(func() -> bool: return old.state == &"offline")
	_equal([old.last_error, old.door.host_version], [&"wrong_version", host.door.version],
			"a game of another version is told which one the room has")
	_equal([_logs[host], _logs[old]], [[], ["state connecting", "state offline"]], "and was never in it")
	old.door.version = host.door.version
	old.join_room(LOCALHOST)
	await _until(func() -> bool: return old.state != &"connecting")
	_equal(old.state, &"connected", "with the same version it gets in")
	_close_games([old, host])


## Two rooms at once, because each takes ENet several seconds to notice. Loading the
## arena stalls a game, and ENet by itself waits up to 30 s for whoever has just
## answered late.
func _a_crash_is_noticed_on_both_ends() -> void:
	var guest_goes: Array[NetworkManagerNode] = await _match_of(["host", "Ana"])
	_port = _free_port()
	var host_goes: Array[NetworkManagerNode] = await _match_of(["host", "Ana"])
	for frame: int in STALL_FRAMES:
		OS.delay_msec(STALL_MSEC)
		await process_frame
	_crash(guest_goes[1])
	_crash(host_goes[0])
	var start_msec: int = Time.get_ticks_msec()
	await _until(func() -> bool:
		return guest_goes[0].peer_at(1) == 0 and host_goes[1].state == &"offline", NOTICED_SEC)
	print("both noticed after %d ms" % (Time.get_ticks_msec() - start_msec))
	_equal([guest_goes[0].state, guest_goes[0].peer_at(1)], [&"hosting", 0],
			"the host misses a guest that crashed right after joining")
	_equal([host_goes[1].last_error, host_goes[1].lost_room], [&"connection_lost", LOCALHOST],
			"a guest misses the host, and knows which room it was")
	_close_games([host_goes.pop_front()])
	host_goes[0].create_room()
	_equal(host_goes[0].lost_room, "", "until it is in another room")
	_close_games(guest_goes)
	_close_games(host_goes)


## The game of a player opened again, a second copy beside it, and a damaged file. The
## numbers start at this check's own port: a game that opens or closes elsewhere on this
## computer would change which one is the first free.
func _a_local_player_is_who_they_were() -> void:
	var first: LocalIdentity = LocalIdentity.new(_identity, _port)
	var second: LocalIdentity = LocalIdentity.new(_identity, _port)
	var was: String = first.credential
	_equal(second.credential != was, true, "two copies open on one computer are two players")
	first = null
	first = LocalIdentity.new(_identity, _port)
	_equal(first.credential, was, "a copy opened again is who it was")
	FileAccess.open(_identity, FileAccess.WRITE).store_string("cut sho")
	second = LocalIdentity.new(_identity, _port)
	_equal([FileAccess.get_file_as_string(_identity).length(), second.credential != was], [64, true],
			"a damaged file gives way to a new key")
	DirAccess.remove_absolute(_identity)


func _match_of(names: Array[String]) -> Array[NetworkManagerNode]:
	var games: Array[NetworkManagerNode] = []
	games.assign(names.map(_logged_game))
	await _gather(games)
	games[0].start_match()
	await _until(func() -> bool: return games.all(func(game: NetworkManagerNode) -> bool: return game.playing))
	return games
