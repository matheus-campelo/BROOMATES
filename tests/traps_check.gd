extends LootGamesCheck
## Two players among the traps of the night: a guest gets thrown, carried and blown away,
## with a piece of loot and the loose hats, and both games show the same.
## Intent: docs/PROGRESS.md M3.9 "cada armadilha afeta magos, chapéus e loot conforme matriz
## de colisão §1, sincronizada pelo host", docs/GDD.md 5.2 ("força vetorial em magos, chapéus
## e loot", "arco parabólico com som exagerado", "esteira rolante acelerada") and 4.2 (what is
## in each place comes out of the seed), and what was asked of the module: always readable
## before it hits, never lethal.
## Run: godot --headless --path . --script res://tests/traps_check.gd

const GUEST: int = 1
## In the open south of the parking lot.
const ASIDE: Vector3 = Vector3(4.0, 0.05, 7.0)
## How far each trap moves everything at least, in whichever place the night puts it: in the
## tightest one a shelf stops it all after 2 m.
const MOVED_M: float = 1.5
const ARC_M: float = 1.0
## Nobody is moved before the fan blows, and a guest shows what it does this much later.
const STILL_M: float = 0.15
const LATE_SHARE: float = 0.08
## The origin of a mine is its middle, and of the others their foot.
const SAME_PLACE_M: float = 0.3

var _shown: TrapsProbe


func _new_probe() -> WinchProbe:
	_shown = TrapsProbe.new()
	return _shown


func _play() -> void:
	await _enter_with(2)
	await _every_place_has_a_trap("the first night")
	_nobody_is_sent_into_the_abyss()
	var first_night: Array[Vector3] = _places()
	_lay_out([&"car_battery"])
	await _the_mine_throws_who_steps_on_it()
	await _the_mine_throws_what_falls_on_it()
	await _the_conveyor_carries()
	await _the_fan_warns_and_then_blows()
	_game.start_night(1, 2)
	await _until(func() -> bool: return _places() != first_night)
	await _every_place_has_a_trap("the next night")
	_equal(_places() == first_night, false, "which has them in other places")
	await _close_room()
	_finish("TRAPS")


## The same one in every game: the traps come in one order everywhere.
func _every_place_has_a_trap(night: String) -> void:
	await _until(_is_the_same_everywhere)
	_equal(_is_the_same_everywhere(), true, "%s has the same trap in each place in every game" % night)
	var kinds: Dictionary[StringName, bool] = {}
	for trap: Node3D in _shown.traps():
		kinds[(trap.get_script() as Script).get_global_name()] = true
	_equal(kinds.size(), 3, "a fan, a mine or a conveyor")


func _is_the_same_everywhere() -> bool:
	var there: Array = _shown.all_show("traps_at")
	for spot: Node in get_nodes_in_group(TrapSync.SPOTS):
		var found: Array = there[0].filter(func(trap: Transform3D) -> bool:
			return trap.origin.distance_to((spot as Node3D).global_position) < SAME_PLACE_M)
		if found.size() != 1:
			return false
	for index: int in there[0].size():
		var hosts: Transform3D = there[0][index]
		var guests: Transform3D = there[1][index]
		if hosts.origin.distance_to(guests.origin) > SAME_PLACE_M or not hosts.basis.is_equal_approx(guests.basis):
			return false
	return true


## Along the whole way that a trap sends somebody there is ground to land on.
func _nobody_is_sent_into_the_abyss() -> void:
	var space: PhysicsDirectSpaceState3D = _arena.get_world_3d().direct_space_state
	var over_nothing: Array[String] = []
	for trap: Node3D in _shown.traps():
		for metres: int in range(1, 8):
			var there: Vector3 = trap.global_transform * Vector3(0.0, 0.0, -metres)
			if space.intersect_ray(PhysicsRayQueryParameters3D.create(
					there + Vector3.UP * 3.0, there + Vector3.DOWN, 1)).is_empty():
				over_nothing.append("%s %.1v" % [trap.name, there])
	_equal(over_nothing, [], "every trap sends along the floor and not into the abyss")


## From behind, so that it throws them over itself.
func _the_mine_throws_who_steps_on_it() -> void:
	var mine: Node3D = _first_trap(SpringMine)
	var way: Vector3 = -mine.global_basis.z
	var there: Vector3 = mine.global_position
	var start: Vector3 = mine.global_transform * Vector3(0.0, 0.05, 1.5)
	_put(GUEST, start)
	await _until(func() -> bool: return _probe.own_place(GUEST).distance_to(start) < SAME_PLACE_M)
	var key: Key = ((KEY_W if way.z < 0.0 else KEY_S) if absf(way.z) > absf(way.x)
			else (KEY_A if way.x < 0.0 else KEY_D))
	_press(GUEST, key, true)
	await _until(func() -> bool: return _probe.count(GUEST, "tumbled", true) == 2)
	_press(GUEST, key, false)
	_equal([_probe.count(GUEST, "tumbled", true), _probe.count(GUEST, "hat", false)], [2, 2],
			"whoever steps on the mine falls over and loses the hat in every game")
	await _all_show("springs", 1, "and every game plays the spring, once")
	var tops: Array[float] = [0.0, 0.0]
	await _until(func() -> bool:
		for viewer: int in 2:
			tops[viewer] = maxf(tops[viewer], _probe.shown(viewer, GUEST)["at"].y - start.y)
		return _probe.count(GUEST, "tumbled", false) == 2)
	var gone_m: float = _wizard_gone_m(there, way).min()
	_equal([tops.min() > ARC_M, gone_m > MOVED_M], [true, true],
			"in an arc over the mine (%.1f m up, %.1f m away)" % [tops.min(), gone_m])
	_equal(mine.global_position.distance_to(there) < SAME_PLACE_M, true, "the mine stays where the night put it")
	_equal([_probe.count(GUEST, "tumbled", false), _shown.shown_by(GUEST, "falls")[GUEST]],
			[2, RescueSync.Fall.NONE], "and whoever flew gets up again alone, still on the island")


func _the_mine_throws_what_falls_on_it() -> void:
	var mine: Node3D = _first_trap(SpringMine)
	_put(GUEST, _lot(ASIDE))
	await _until_all_do(mine, "SET")
	var over: Vector3 = mine.global_position + Vector3.UP
	_lay_things(over)
	await _until_all_do(mine, "SPRUNG")
	var way: Vector3 = -mine.global_basis.z
	await _until(func() -> bool: return _things_gone_m(over, way).min() > MOVED_M)
	_equal(_things_gone_m(over, way).min() > MOVED_M, true,
			"the mine throws loot and hats the same way in every game")


func _the_conveyor_carries() -> void:
	var belt: Node3D = _first_trap(Conveyor)
	var stand: Vector3 = belt.global_transform * Vector3(0.0, 0.4, 1.3)
	var drop: Vector3 = belt.global_transform * Vector3(0.0, 0.7, 0.7)
	_equal(_shown.all_show("traps_do")[GUEST][_index(belt)], "runs", "a conveyor is heard from afar")
	_put(GUEST, stand)
	_lay_things(drop)
	var least_m: Callable = func() -> float:
		var way: Vector3 = -belt.global_basis.z
		return (_wizard_gone_m(stand, way) + _things_gone_m(drop, way)).min()
	await _until(func() -> bool: return least_m.call() > MOVED_M)
	_equal(least_m.call() > MOVED_M, true,
			"it carries whoever stands still, loot and hats in every game (%.1f m)" % least_m.call())


func _the_fan_warns_and_then_blows() -> void:
	var fan: Node3D = _first_trap(IndustrialFan)
	var way: Vector3 = -fan.global_basis.z
	var stand: Vector3 = fan.global_transform * Vector3(0.3, 0.05, -1.4)
	var drop: Vector3 = fan.global_transform * Vector3(-0.4, 0.4, -1.6)
	await _until_all_do(fan, "blows")
	await _until_all_do(fan, "rests")
	_put(GUEST, stand)
	_lay_things(drop)
	await _until_all_do(fan, "hums")
	var early_m: float = 0.0
	var has_blown: bool = false
	var apart: int = 0
	var ticks: int = 0
	while _shown.shown_by(GUEST, "traps_do")[_index(fan)] != "rests" and ticks < 600:
		var doing: Array = _shown.all_show("traps_do").map(func(traps: Array) -> String: return traps[_index(fan)])
		has_blown = has_blown or "blows" in doing
		if not has_blown:
			early_m = maxf(early_m, (_wizard_gone_m(stand, way) + _things_gone_m(drop, way)).max())
		apart += int(doing[0] != doing[1])
		ticks += 1
		await physics_frame
	_equal(early_m < STILL_M, true, "the fan hums before it blows, and nothing moves yet (%.2f m)" % early_m)
	_equal(apart < ticks * LATE_SHARE, true, "every game shows it blow at the same time (%d of %d ticks apart)"
			% [apart, ticks])
	var least_m: float = (_wizard_gone_m(stand, way) + _things_gone_m(drop, way)).min()
	_equal(least_m > MOVED_M, true, "and it blows a wizard, loot and hats away in every game (%.1f m)" % least_m)


## The loot of tonight and, in each game, the hats and beards of the falls.
func _lay_things(there: Vector3) -> void:
	_lay(0, there)
	(_probe as BookProbe).put_aside_hats_and_beards.rpc(there)


## In each game, how far the guest went from there along that way.
func _wizard_gone_m(from: Vector3, way: Vector3) -> Array[float]:
	var gone: Array[float] = []
	for viewer: int in 2:
		gone.append((_probe.shown(viewer, GUEST)["at"] - from).dot(way))
	return gone


## In each game, how far the loot and the hat that went least did. No hat went nowhere.
func _things_gone_m(from: Vector3, way: Vector3) -> Array[float]:
	var gone: Array[float] = []
	for viewer: int in 2:
		var loose: Array = _shown.shown_by(viewer, "loose")
		var hats: Array = loose.map(func(at: Vector3) -> float: return (at - from).dot(way))
		gone.append(0.0 if hats.is_empty() else hats.min())
		gone.append((_shown.shown_by(viewer, "loot_at")[0] - from).dot(way))
	return gone


func _until_all_do(trap: Node3D, doing: String) -> void:
	await _until(func() -> bool:
		return _shown.all_show("traps_do").all(func(traps: Array) -> bool: return traps[_index(trap)] == doing))


func _first_trap(kind: Script) -> Node3D:
	return _shown.traps().filter(func(trap: Node3D) -> bool: return is_instance_of(trap, kind))[0]


func _index(trap: Node3D) -> int:
	return _shown.traps().find(trap)


func _places() -> Array[Vector3]:
	var there: Array[Vector3] = []
	for trap: Node3D in _shown.traps():
		there.append(trap.global_position)
	return there
