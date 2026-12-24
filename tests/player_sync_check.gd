extends GamesCheck
## Four real games on this computer: this process hosts and starts three more, and
## all of them go from the menu into the arena.
## Intent: docs/PROGRESS.md M1.2 "4 instancias veem os 4 magos se movendo; predicao
## so no proprio personagem" and docs/CONTRACTS.md 7 (only the host moves somebody
## else's wizard; a guest who leaves does not end the session; the host does).
## Run: godot --headless --path . --script res://tests/player_sync_check.gd

## CONTRACTS 12: P1 to P4 side by side, the first two on the edge of the broom's pad.
const STARTS: Array[Vector3] = [Vector3(-1.1, 0.06, 16.2), Vector3(1.1, 0.06, 16.2),
		Vector3(-3.3, 0.0, 16.2), Vector3(3.3, 0.0, 16.2)]
## A wizard walks 0.52 m in those 100 ms; the reports read here may be 2 ticks old.
const BUFFERED_M: float = 0.3
## Straight ahead to the east is the pit. From a wizard's own start the post of the
## pit's sign can stand in the way.
const BY_THE_PIT: Vector3 = Vector3(9.0, 0.0, 16.2)
## A game that crashes says no goodbye; ENet gives up on it after 5 to 30 s.
const ENET_GIVES_UP_SEC: float = 31.0

var _probe: SyncProbe = SyncProbe.new()


func _add_probe() -> void:
	_probe.name = &"Probe"
	root.add_child(_probe)


func _play() -> void:
	for guest: int in 3:
		_open_game()
	await _until(func() -> bool: return _net.peer_at(3) != 0)
	_the_buffer_keeps_its_rules()
	await _everyone_meets_in_the_arena()
	await _stamps_are_even_at_55_fps()
	await _each_wizard_walks_in_every_game()
	await _one_press_is_one_jump_everywhere()
	await _poses_are_seen_everywhere()
	await _own_wizard_does_not_wait_for_the_host()
	await _nobody_moves_another_wizard()
	await _a_fall_comes_back_everywhere()
	await _a_wizard_inside_another_does_not_push_it()
	await _a_refusal_buys_no_distance()
	await _guests_leave_and_arrive()
	await _close_room()
	_finish("PLAYER SYNC")


## CONTRACTS 7.1: late packets are dropped, the display runs 100 ms behind, goes
## on for at most 250 ms without news, and never glides to where the host put it.
func _the_buffer_keeps_its_rules() -> void:
	var buffer: SnapshotBuffer = SnapshotBuffer.new()
	for tenth: int in [0, 1, 3, 2]:
		var walked: BodySnapshot = BodySnapshot.new()
		walked.time = 5.0 + tenth * 0.1
		walked.position.x = tenth
		walked.velocity.x = 10.0
		_equal(buffer.push(walked, tenth * 0.1), tenth != 2, "packet %d is played or dropped" % tenth)
	var shown: Array = [0.25, 0.4, 0.5, 0.65, 2.0].map(func(now: float) -> float:
		return snappedf(buffer.sample(now, 0.0).position.x, 0.01))
	_equal(shown, [1.5, 3.0, 4.0, 5.5, 5.5], "100 ms behind, then at most 250 ms by velocity")
	var put: BodySnapshot = BodySnapshot.new()
	put.time = 7.2
	put.position.x = 50.0
	put.teleports = 1
	buffer.push(put, 2.2)
	_equal([buffer.sample(2.25, 0.0).position.x < 6.0, buffer.sample(2.31, 0.0).position.x], [true, 50.0],
			"it jumps to where the host put it")
	_a_slower_route_rebuffers()


## The route gets 350 ms slower mid-flight (a relay change, a busy Wi-Fi): the
## remembered least delayed packet is from the old route, so it must re-delay.
func _a_slower_route_rebuffers() -> void:
	var buffer: SnapshotBuffer = SnapshotBuffer.new()
	var pending: Array = []
	var before: Vector3 = Vector3.INF
	var before_yaw: float = 0.0
	var worst: float = 0.0
	var counts: Array[int] = [0, 0]  # frozen ticks, ticks with a stepped turn
	for tick: int in 720:
		var now: float = tick / 60.0
		if tick % 2 == 0:
			var a: float = 0.4 * now
			var snap: BodySnapshot = BodySnapshot.new()
			snap.time = now
			snap.position = Vector3(20.0 * sin(a), 5.0, 20.0 * (1.0 - cos(a)))
			snap.velocity = Vector3(8.0 * cos(a), 0.0, 8.0 * sin(a))
			snap.rotation = Quaternion(Vector3.UP, -a)
			pending.append([now + (0.04 if now < 3.0 else 0.39), snap])
		for p: Array in pending.filter(func(p: Array) -> bool: return p[0] <= now):
			buffer.push(p[1], p[0])
		pending = pending.filter(func(p: Array) -> bool: return p[0] > now)
		if buffer.is_empty(): continue
		var shown: BodySnapshot = buffer.sample(now, 1.0 / 60.0)
		if now >= 5.0 and before != Vector3.INF:
			worst = maxf(worst, (shown.position - before - shown.velocity / 60.0).length())
			counts[0] += int(shown.position.distance_to(before) < 0.001)
			counts[1] += int(absf(angle_difference(shown.rotation.get_euler().y, before_yaw)) < 0.000001)
		before = shown.position
		before_yaw = shown.rotation.get_euler().y
	_equal([worst < 0.02, counts], [true, [0, 0]], "a slower route re-delays (%.3f m)" % worst)


func _everyone_meets_in_the_arena() -> void:
	current_scene.call(&"_depart")
	await _until(func() -> bool: return _probe.games_showing(4) == 4)
	_equal(_probe.games_showing(4), 4, "every game shows the four wizards")
	for slot: int in 4:
		await _until(func() -> bool: return _probe.seen_at(slot, STARTS[slot]) == 4)
		_equal(_probe.seen_at(slot, STARTS[slot]), 4, "wizard %d stands at its own start in every game" % (slot + 1))


## CONTRACTS 7.2: one even step per physics tick. At 55 frames a second some frames
## run two ticks, and a stamp that followed the real clock would hardly move there.
func _stamps_are_even_at_55_fps() -> void:
	Engine.max_fps = 55
	await _wait(0.5)
	var steps_ms: Array[float] = await _probe.stamp_steps_ms(120)
	Engine.max_fps = 60
	_equal([steps_ms.min() > 12.0, steps_ms.max() < 20.0], [true, true],
			"at 55 frames a second every stamp is about 16.7 ms after the last one")


func _each_wizard_walks_in_every_game() -> void:
	for slot: int in 4:
		var before: Array[Vector3] = _probe.places()
		_press(slot, KEY_W, true)
		await _until(func() -> bool: return before[slot].z - _probe.place(slot).z > 1.5)
		var others: Array = range(4).filter(func(other: int) -> bool: return other != slot)
		var behind: Array = others.map(func(other: int) -> float:
			return _probe.shown(other, slot)["at"].z - _probe.own_place(slot).z)
		_press(slot, KEY_W, false)
		await _until(_probe.at_rest)
		_equal([before[slot].z - _probe.place(slot).z > 1.5, _probe.seen_at(slot, _probe.own_place(slot))], [true, 4],
				"wizard %d walked and every game shows it where it stopped" % (slot + 1))
		_equal(others.all(func(other: int) -> bool: return _probe.seen_at(other, before[other]) == 4),
				true, "and nobody else moved")
		_equal(behind.min() > BUFFERED_M, true, "no game showed it without the 100 ms of CONTRACTS 7.1")


## PlayerInput gives a key press to the first read of a frame only, and a slow game
## runs several physics ticks in one frame.
func _one_press_is_one_jump_everywhere() -> void:
	_probe.set_max_fps.rpc_id(_net.peer_at(1), 20)
	_press(1, KEY_SPACE, true)
	await _until(func() -> bool: return _probe.count(1, "jumps", 1) == 4)
	_press(1, KEY_SPACE, false)
	await _until(_probe.at_rest)
	_equal(_probe.count(1, "jumps", 1), 4, "one press at 20 frames a second is one jump in every game")
	_probe.set_max_fps.rpc_id(_net.peer_at(1), 60)


func _poses_are_seen_everywhere() -> void:
	_press(2, KEY_C, true)
	await _until(func() -> bool: return _probe.count(2, "crouching", true) == 4)
	_equal(_probe.count(2, "crouching", true), 4, "a crouch is seen in every game")
	_press(2, KEY_C, false)
	_probe.tumble.rpc_id(_net.peer_at(2))
	await _until(func() -> bool: return _probe.count(2, "tumbled", true) == 4)
	_equal([_probe.count(2, "tumbled", true), _probe.count(2, "hat", false)], [4, 4],
			"a tumble and the lost hat are seen in every game")
	await _until(func() -> bool: return _probe.count(2, "tumbled", false) == 4)
	_equal(_probe.count(2, "tumbled", false), 4, "and so is getting up")


func _own_wizard_does_not_wait_for_the_host() -> void:
	var told: Array[float] = []
	_probe.walked_alone.connect(func(first: float, own: float, other: float) -> void:
		told.append_array([first, own, other]))
	_press(2, KEY_W, true)
	await _until(func() -> bool: return _probe.count(2, "crouching", false) == 4)
	_probe.walk_alone.rpc_id(_net.peer_at(1), 2)
	root.multiplayer.poll()  # sends it before going silent
	OS.delay_msec(1500)
	await _until(func() -> bool: return told.size() == 3)
	_press(2, KEY_W, false)
	_equal([told[0] > 0.0, told[1] > 2.0], [true, true],
			"with the host silent the own wizard walks at once and goes on")
	_equal(told[2], 0.0, "and the others stop where the host last put them")
	await _until(_probe.at_rest)
	_equal([_probe.at_rest(), _probe.returns()], [true, 0], "nobody is pulled back afterwards")


func _nobody_moves_another_wizard() -> void:
	var before: Array[Vector3] = _probe.places()
	_probe.cheat.rpc_id(_net.peer_at(3), _net.peer_at(1))
	await _wait(0.5)
	_equal(range(4).map(func(slot: int) -> int: return _probe.seen_at(slot, before[slot])), [4, 4, 4, 4],
			"forged and broken messages move nobody in any game")
	var claims: Dictionary[String, Vector3] = {
		"50 m away": before[3] + Vector3(0.0, 0.0, -50.0), "inside the wall": Vector3(3.3, 0.1, 20.0)}
	for claim: String in claims:
		var returns: int = _probe.returns()
		_probe.claim.rpc_id(_net.peer_at(3), claims[claim])
		await _until(func() -> bool: return _probe.returns() == returns + 4)
		_equal([_probe.returns() - returns, _probe.seen_at(3, before[3])], [4, 4],
				"a guest that says it is %s is sent back in every game" % claim)


func _a_fall_comes_back_everywhere() -> void:
	_probe.stand_at.rpc_id(_net.peer_at(3), BY_THE_PIT)
	await _until(func() -> bool: return _probe.seen_at(3, BY_THE_PIT) == 4)
	var returns: int = _probe.returns()
	_press(3, KEY_D, true)
	await _until(func() -> bool: return _probe.place(3).y < -1.0)
	_press(3, KEY_D, false)
	await _until(func() -> bool: return _probe.returns() == returns + 4 and _probe.at_rest())
	_equal([_probe.returns() - returns, _nearest_start_m(_probe.own_place(3)) < SyncProbe.SAME_PLACE_M, _probe.seen_at(3, _probe.own_place(3))],
			[4, true, 4], "a guest that fell is back at a start in every game, once")


func _a_wizard_inside_another_does_not_push_it() -> void:
	var before: Vector3 = _probe.place(1)
	_probe.stand_at.rpc_id(_net.peer_at(3), before)
	await _until(func() -> bool: return _probe.seen_at(3, before) == 4 and _probe.at_rest())
	_equal([_probe.seen_at(3, before), _probe.seen_at(1, before)], [4, 4],
			"a guest that steps right into another wizard does not push it")


## CONTRACTS 7.2: 12 m at once after a second standing still, and a refusal does not
## renew them.
func _a_refusal_buys_no_distance() -> void:
	await _wait(1.1)
	var before: Vector3 = _probe.place(3)
	var returns: int = _probe.returns()
	_probe.jump_after_refusals.rpc_id(_net.peer_at(3), 2, 11.0)
	await _until(func() -> bool: return _probe.returns() > returns and _probe.at_rest())
	_equal(roundi(before.distance_to(_probe.place(3))), 11,
			"a guest that gets itself refused before every 11 m jump makes only the first")


func _guests_leave_and_arrive() -> void:
	_probe.close_game.rpc_id(_net.peer_at(1))
	await _until(func() -> bool: return _probe.games_showing(3) == 3)
	_equal(_probe.games_showing(3), 3, "the wizard of a closed game goes away, the others play on")
	_open_game()
	await _until(func() -> bool: return _probe.games_showing(4) == 4)
	_equal(_probe.games_showing(4), 4, "somebody who enters later goes straight to the arena")
	_probe.crash_game.rpc_id(_net.peer_at(2))
	await _until(func() -> bool: return _probe.games_showing(3) == 3, ENET_GIVES_UP_SEC)
	_equal(_probe.games_showing(3), 3, "the wizard of a game that crashed goes away too")


func _press(slot: int, key: Key, down: bool) -> void:
	_probe.press.rpc_id(_net.peer_at(slot), key, down)


func _nearest_start_m(place: Vector3) -> float:
	return STARTS.map(func(start: Vector3) -> float: return place.distance_to(start)).min()
