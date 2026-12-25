extends BookGamesCheck
## Two players and then a third use the six items of a night in several real games: the
## horn, the toaster, the extinguisher, the generator with the shop it opens, the cash
## register and the monitor.
## Intent: the table of docs/GDD.md 3.5 (what each item does besides being sold), the radii
## of docs/CONTRACTS.md 5 for what the inspector will hear, and 7 for a host that decides.
## Run: godot --headless --path . --script res://tests/dual_use_check.gd

const HOST: int = 0
const USER: int = 1
const LATE: int = 2
enum { HORN, TOASTER, JET, GENERATOR, REGISTER, MONITOR }
const NAMES: Array[StringName] = [&"truck_horn", &"cursed_toaster", &"arcane_extinguisher",
		&"portable_generator", &"golden_register", &"golden_monitor"]
const WHOLE: Array = [40, 70, 90, 220, 260, 320, 0, 0, 0, 0]
## In the open south of the yard, with room to the north.
const YARD: Vector3 = Vector3(6.0, 0.05, 17.0)
## In the north of the yard, for the ones that wait their turn.
const AWAY: Vector3 = Vector3(-6.0, 0.6, -6.0)

var _items: ItemProbe
var _arena: GreyboxArena
var _loot: Array[LootItem] = []
## What the host said for the enemies of M3: who made a noise and from how far it is
## heard, and how far and for how long a stun goes.
var _noises: Array[Array] = []
var _stuns: Array[Array] = []


func _new_probe() -> WinchProbe:
	_items = ItemProbe.new()
	return _items


func _play() -> void:
	await _enter_with(2)
	_arena = current_scene.get_node(^"GreyboxArena") as GreyboxArena
	_loot = _items.loot()
	var sync: LootSync = current_scene.get_node(^"LootSync") as LootSync
	sync.noise_emitted.connect(func(_from: Vector3, radius: float, tag: StringName) -> void:
		_noises.append([tag, radius]))
	sync.stun_emitted.connect(func(_from: Vector3, radius: float, seconds: float) -> void:
		_stuns.append([radius, seconds]))
	var night: Array[ItemData] = []
	for item_name: StringName in NAMES:
		night.append(load("res://data/items/%s.tres" % item_name) as ItemData)
	sync.lay_out(night)
	await _the_best_piece_is_behind_the_shutter()
	await _the_horn_is_heard_and_makes_friends_jump()
	await _the_toaster_lights_up_and_stuns()
	await _the_extinguisher_pushes_and_wears_out()
	await _the_generator_opens_the_shop()
	await _who_enters_later_finds_it_running()
	await _the_shutter_waits_for_who_is_inside()
	await _the_register_rattles_on_the_way()
	await _the_monitor_takes_two_and_leans_the_broom()
	await _only_the_hands_that_have_it_use_it()
	await _close_room()
	_finish("DUAL USE")


func _the_best_piece_is_behind_the_shutter() -> void:
	await _all_show("kinds", NAMES + [&"", &"", &"", &""], "every game has the same six items")
	await _all_show("loot", WHOLE, "at what they are worth")
	var spot: Vector3 = (_items.door().get_node(^"LockedSpot") as Node3D).global_position
	await _until(func() -> bool: return _monitor_off_m(spot).max() < 0.4)
	_equal([_monitor_off_m(spot).max() < 0.4, _probe.all_show("door")], [true, _in_each_game("shut")],
			"on the night of a generator the best piece waits in the shop, behind its shutter")


func _monitor_off_m(spot: Vector3) -> Array:
	return _probe.all_show("loot_at").map(func(places: Array) -> float: return places[MONITOR].distance_to(spot))


## Blown by the guest with F, and then by the host with LT of a gamepad.
func _the_horn_is_heard_and_makes_friends_jump() -> void:
	_put(HOST, YARD + Vector3(2.5, 0.0, 0.0))
	await _take(USER, HORN, YARD, "[F] Buzinar")
	await _tap(USER, KEY_F)
	_equal(await _jumpers(), [HOST], "the horn makes the friend beside it jump, not who blows it")
	_equal(_noises, [[&"truck_horn", 25.0]], "and is heard from 25 m, once")
	await _tap(USER, KEY_E)
	_put(USER, YARD + Vector3(-2.5, 0.0, 0.0))
	await _take(HOST, HORN, YARD, "[F] Buzinar")
	tilt_pad(JOY_AXIS_TRIGGER_LEFT, 1.0)
	_equal(await _jumpers(), [USER], "with a gamepad too, in the game of a guest")
	tilt_pad(JOY_AXIS_TRIGGER_LEFT, 0.0)
	await _tap(HOST, KEY_E)


## Whoever leaves the ground in the next second, in their own game.
func _jumpers() -> Array:
	var jumped: Dictionary[int, bool] = {}
	for tick: int in Engine.physics_ticks_per_second:
		await physics_frame
		for slot: int in _probe.players():
			if _probe.own_place(slot).y > 0.25:
				jumped[slot] = true
	return jumped.keys()


func _the_toaster_lights_up_and_stuns() -> void:
	_noises.clear()
	await _take(USER, TOASTER, YARD, "[F] Torrar: luz por 12 s")
	await _tap(USER, KEY_F)
	await _all_show("signs", ["light"], "the toaster lights up in every game")
	await _wait(1.5)
	_equal([_stuns, _noises.slice(0, 1), _noises.size() > 1], [[[4.0, 3.0]], [[&"cursed_toaster", 10.0]], true],
			"stuns once what is within 4 m, and is heard from 10 m for as long as it is on")
	await _tap(USER, KEY_E)
	await _all_show("carriers", _nobody(), "put down")
	await _all_show("signs", ["light"], "it still lights the room")
	await _until(func() -> bool: return _probe.each_shows("signs", []), 14.0)
	_equal(_probe.all_show("signs"), _in_each_game([]), "until it is done")


## 15 % of 90 coins a second, by the clock of the host.
func _the_extinguisher_pushes_and_wears_out() -> void:
	await _take(USER, JET, YARD, "[F] Jato (segure) · vale 90")
	_aim(USER, YARD + Vector3(0.0, 1.2, -20.0))
	await _wait(0.3)
	_press(USER, KEY_F, true)
	await _all_show("signs", ["foam"], "the extinguisher blows foam in every game")
	await _until(func() -> bool: return _probe.own_place(USER).z < YARD.z - 3.0)
	_equal(_probe.own_place(USER).z < YARD.z - 3.0, true, "and takes whoever holds it where they look, without a step")
	_press(USER, KEY_F, false)
	await _all_show("signs", [], "until the key is up")
	var before: int = _loot[JET].worth()
	await _all_show("loot", _with(JET, before), "every game knows what is left of it")
	_put(USER, YARD)
	_aim(USER, YARD + Vector3(0.0, 20.0, 4.0))
	await _wait(0.5)
	_press(USER, KEY_F, true)
	await _until(func() -> bool: return _loot[JET].worth() < before)
	var start: int = Engine.get_physics_frames()
	var left: int = _loot[JET].worth()
	await _until(func() -> bool: return _loot[JET].worth() <= left - 27)
	var seconds: float = float(Engine.get_physics_frames() - start) / Engine.physics_ticks_per_second
	_equal(absf(seconds - 2.0) < 0.15, true, "27 coins, 30 %% of it, take 2 s (%.2f)" % seconds)
	_equal(_probe.all_show("losses"), _in_each_game([]), "and what is spent was not broken")
	_probe.tumble.rpc_id(_net.peer_at(USER))
	await _all_show("signs", [], "a fall takes it out of the hands and stops it")
	_press(USER, KEY_F, false)
	await _until(func() -> bool: return _probe.players().all(
			func(slot: int) -> bool: return not _probe.shown(slot, USER)["tumbled"]))
	ItemWorth.set_integrity(_loot[JET], 0.05)
	# Away from the hat and the beard of that fall: E takes whatever is closest.
	await _take(USER, JET, YARD + Vector3(-6.0, 0.0, 0.0), "[F] Jato (segure) · vale 5")
	_press(USER, KEY_F, true)
	await _shows(USER, "prompt", "Arremessar")
	await _all_show("signs", [], "empty, it blows no more")
	await _all_show("loot", _with(JET, 0), "and is worth nothing")
	_press(USER, KEY_F, false)
	await _tap(USER, KEY_E)


func _the_generator_opens_the_shop() -> void:
	_noises.clear()
	var front: Vector3 = _items.door().global_position + Vector3(0.0, 0.1, 4.0)
	await _take(USER, GENERATOR, front, "[F] Ligar o gerador")
	_equal(_probe.all_show("door"), _in_each_game("shut"), "a generator that is off opens nothing")
	await _tap(USER, KEY_F)
	await _all_show("signs", ["hum"], "it runs in every game")
	await _all_show("door", "open", "and the shutter goes up")
	_equal(_noises.slice(0, 1), [[&"portable_generator", 12.0]], "its hum is heard from 12 m")


func _who_enters_later_finds_it_running() -> void:
	await _enter_with(3)
	await _all_show("kinds", NAMES + [&"", &"", &"", &""], "who enters later has the same items")
	await _all_show("loot", _with(JET, 0), "as worn as they are")
	await _all_show("carriers", _nobody([USER]), "the generator in the same hands")
	await _all_show("signs", ["hum"], "running")
	await _all_show("door", "open", "and the shop open")


func _the_shutter_waits_for_who_is_inside() -> void:
	_put(LATE, _items.door().global_position + Vector3(0.8, 0.1, -1.5))
	await _wait(0.5)
	await _tap(USER, KEY_F)
	await _all_show("signs", [], "the generator stops")
	await _wait(2.0)
	_equal(_probe.all_show("door"), _in_each_game("open"), "the shutter does not come down with somebody inside")
	_put(LATE, YARD + Vector3(3.0, 0.0, 0.0))
	await _all_show("door", "shut", "only once they are out")
	await _tap(USER, KEY_E)


func _the_register_rattles_on_the_way() -> void:
	await _take(USER, REGISTER, YARD, "[F] Arremessar")
	_noises.clear()
	await _wait(1.0)
	_equal([_noises, _probe.all_show("rattled")], [[], _in_each_game(false)], "whoever stands still with the register is quiet")
	_put(LATE, YARD + Vector3(-3.0, 0.0, 0.0))
	await _walk_to(USER, YARD + Vector3(0.0, 0.0, -6.0), 1.0, 2.0)
	await _all_show("rattled", true, "walking, its drawer rattles in every game")
	_equal(_noises.size() > 1 and _noises.all(func(noise: Array) -> bool: return noise == [&"golden_register", 12.0]),
			true, "and is heard from 12 m (%s)" % [_noises])
	await _tap(USER, KEY_E)


func _the_monitor_takes_two_and_leans_the_broom() -> void:
	await _take(USER, MONITOR, YARD, "[F] Arremessar")
	_put(LATE, YARD + Vector3(0.9, 0.0, 0.0))
	await _shows(LATE, "prompt", "[E] Ajudar a carregar")
	await _tap(LATE, KEY_E)
	await _all_show("carriers", _nobody([], [USER, LATE]), "two carry the monitor, in every game")
	await _tap(LATE, KEY_E)
	await _tap(USER, KEY_E)
	await _all_show("carriers", _nobody(), "and put it down")
	var broom: Broom = _probe.broom()
	broom.get_cargo().deposit(_loot[MONITOR], broom.global_transform * Vector3(1.5, 0.0, 0.0))
	await _until(func() -> bool: return _probe.all_show("load").all(_leans_with_55_kg))
	_equal(_probe.all_show("load").map(_leans_with_55_kg), _in_each_game(true),
			"in the basket its 55 kg pull the broom to one side (%s)" % [_probe.all_show("load")[0]])


func _leans_with_55_kg(load_shown: Array) -> bool:
	return is_equal_approx(load_shown[0], 55.0) and absf(load_shown[1]) > 0.1


func _only_the_hands_that_have_it_use_it() -> void:
	await _take(USER, HORN, YARD, "[F] Buzinar")
	_noises.clear()
	_items.cheat_at_items.rpc_id(_net.peer_at(LATE))
	await _wait(0.6)
	_equal([_noises, _probe.all_show("signs")], [[], _in_each_game([])], "nobody uses what is not in their hands")


## It lies alone before that player, wherever they face, who picks it up with E.
func _take(slot: int, index: int, there: Vector3, prompt: String) -> void:
	for other: int in [HORN, TOASTER, JET, GENERATOR, REGISTER]:
		if other != index:
			_arena.place_body(_loot[other], AWAY + Vector3(other * 1.5, 0.0, 0.0))
	_put(slot, there)
	await _until(func() -> bool: return _probe.place(slot).distance_to(there) < 0.3)
	var hands: CarryHands = CarryHands.of(_probe.crew().wizard_at(slot))
	_arena.place_body(_loot[index], hands.global_transform * Vector3(0.0, 0.5, -1.1))
	await _until(func() -> bool: return hands.can_reach(_loot[index]))
	await _shows(slot, "prompt", "[E] Pegar " + _loot[index].data.display_name)
	await _tap(slot, KEY_E)
	await _shows(slot, "prompt", prompt)


func _with(index: int, coins: int) -> Array:
	var worth: Array = WHOLE.duplicate()
	worth[index] = coins
	return worth


## Whose hands each of the ten slots is in, when only those two may be in any.
func _nobody(generator: Array[int] = [], monitor: Array[int] = []) -> Array:
	var carriers: Array = range(WHOLE.size()).map(func(_index: int) -> Array[int]: return [] as Array[int])
	carriers[GENERATOR] = generator
	carriers[MONITOR] = monitor
	return carriers
