extends LootGamesCheck # seconds: 30 # green: ^MAGNET SUMMARY: [1-9][0-9]* passed, 0 failed
## Two players on the island of the night with Ímã Caótico: a guest copies it, brings the
## metal that lies around, runs the host over with a shopping cart, finds out what it does
## not reach and calls a mine.
## Intent: docs/PROGRESS.md M3.5 "puxa loot metálico, carrinhos e minas num raio de 10m com
## autoridade do host", docs/GDD.md 3.4 ("puxa carrinhos, minas e armadilhas metálicas em
## alta velocidade", "fogo amigo físico sempre ativo") and 3.5 (only a generator opens the
## shop with the best piece), and the base value of 70 that the four spells share.
## Run: godot --headless --path . --script res://tests/magnet_check.gd

const HOST: int = 0
const CASTER: int = 1
const MAGNET: String = "Ímã Caótico"
## In the open south of the parking lot, more than 10 m from where the carts wait.
const HERE: Vector3 = Vector3(4.0, 0.05, 7.0)
const HOSTS_SPOT: Vector3 = Vector3(9.0, 0.05, 7.0)
enum { BATTERY, TOASTER, PART, BOTTLES, REGISTER, HORN }
const NAMES: Array[StringName] = [&"car_battery", &"cursed_toaster", &"broken_part",
		&"bottle_crate", &"golden_register", &"truck_horn"]
const METAL_IN_REACH: Array = [BATTERY, TOASTER, PART]
## The first two come one behind the other. The register is metal too, but lies 11 m from
## the caster.
const PLACES: Array[Vector3] = [Vector3(4.0, 0.46, 1.0), Vector3(4.0, 0.46, -1.5),
		Vector3(9.5, 0.46, 11.5), Vector3(7.0, 0.6, 3.5), Vector3(4.0, 0.46, -4.0)]
## What came lies around the caster, and what did not is where it was.
const BESIDE_M: float = 3.0
const SAME_PLACE_M: float = 0.5
## A wizard runs at less than half of it.
const HIGH_SPEED: float = 10.0

var _shown: MagnetProbe


func _new_probe() -> WinchProbe:
	_shown = MagnetProbe.new()
	return _shown


func _play() -> void:
	await _enter_with(2)
	await _the_carts_wait_in_the_lot("the first night has its carts in the lot in every game")
	await _the_altar_teaches_it()
	await _the_metal_around_comes_and_nothing_else()
	await _a_cart_runs_over_who_is_in_its_way()
	await _the_shutter_keeps_what_is_behind_it()
	await _a_mine_comes_and_springs_on_the_caster()
	_game.start_night(1, 2)
	await _the_carts_wait_in_the_lot("the next night they are back in their places")
	await _close_room()
	_finish("MAGNET")


func _the_carts_wait_in_the_lot(text: String) -> void:
	var spots: Array = get_nodes_in_group(LootSync.CART_SPOTS).map(func(spot: Node) -> Vector3:
		return (spot as Node3D).global_position)
	_equal(spots.size() > 0 and spots.size() == _shown.carts().size(), true, "each cart has a place")
	await _until(func() -> bool: return _off_m("carts_at", spots).max() < SAME_PLACE_M)
	_equal(_off_m("carts_at", spots).max() < SAME_PLACE_M, true, text)


func _the_altar_teaches_it() -> void:
	var altars: Array[Node] = _altars.filter(func(altar: Node) -> bool:
		return (altar as SpellAltar).spell.display_name == MAGNET)
	_equal(altars.is_empty(), false, "an altar of the island has the magnet")
	CarryHands.of(_probe.crew().wizard_at(CASTER)).grab_body(_probe.crate(WinchProbe.BOOK))
	_put_beside_altar(CASTER, _altars.find(altars[0]))
	await _all_show("page", MAGNET + "\n1 carga · 70 moedas", "copied, it is worth what the others are")
	_economy.pages = {&"chaotic_magnet": 2}
	_economy.equip_page(&"chaotic_magnet")
	await _tap(CASTER, KEY_E)
	await _has_left(3)


## The host has a horn in hands meanwhile, five metres away.
func _the_metal_around_comes_and_nothing_else() -> void:
	_lay_out(NAMES)
	for index: int in PLACES.size():
		_lay(index, _lot(PLACES[index]))
	_put(CASTER, _lot(HERE))
	_put(HOST, _lot(HOSTS_SPOT))
	await _until(func() -> bool: return _probe.own_place(CASTER).distance_to(_lot(HERE)) < SAME_PLACE_M)
	await _every_game_has_them_whole("six pieces lie around")
	CarryHands.of(_probe.wizard()).grab_body(_loot[HORN])
	var held: Array = _loot.map(func(item: LootItem) -> Array: return [HOST] if item == _loot[HORN] else [])
	await _all_show("carriers", held, "the host holds a horn")
	await _wait(1.0)
	await _cast()
	var came: Callable = func() -> Array:
		return _probe.all_show("loot_at").map(func(places: Array) -> Array:
			return range(NAMES.size()).filter(func(index: int) -> bool:
				return places[index].distance_to(_lot(HERE)) < BESIDE_M))
	await _until(func() -> bool: return came.call() == _in_each_game(METAL_IN_REACH))
	_equal(came.call(), _in_each_game(METAL_IN_REACH),
			"in every game the metal within 10 m comes to the caster, wherever they look")
	await _wait(1.0)
	_equal([BOTTLES, REGISTER].map(func(index: int) -> bool:
		return _loot[index].global_position.distance_to(_lot(PLACES[index])) < SAME_PLACE_M), [true, true],
			"what is not metal, or lies farther, stays")
	_equal(_probe.all_show("carriers"), _in_each_game(held), "and so does what a friend has in hands")
	await _every_game_has_them_whole("and nothing broke on the way")
	await _has_left(2)


## It waits 9 m away with the host in between.
func _a_cart_runs_over_who_is_in_its_way() -> void:
	var cart: RigidBody3D = _shown.carts()[0] as RigidBody3D
	_arena.place(cart, _lot(HERE + Vector3(0.0, 0.5, -9.0)), BodySnapshot.Move.LAID_OUT)
	_put(HOST, _lot(HERE + Vector3(0.0, 0.0, -4.0)))
	for index: int in _loot.size():
		_lay(index, AWAY + Vector3(index * 1.5, 0.0, 0.0))
	await _wait(1.0)
	await _cast()
	var fastest: float = await _fastest_until_falls(HOST, cart)
	_equal([_probe.count(HOST, "tumbled", true), _probe.count(HOST, "hat", false)], [2, 2],
			"a cart comes and knocks over the friend in its way in every game")
	_equal(fastest > HIGH_SPEED, true, "at high speed (%.1f m/s)" % fastest)
	_equal(_probe.count(CASTER, "tumbled", false), 2, "and the caster still stands")
	await _has_left(1)


## The night of a generator, with the register locked in the shop and the horn in the hands
## of the friend beside the caster.
func _the_shutter_keeps_what_is_behind_it() -> void:
	_lay_out([&"portable_generator", &"golden_register", &"truck_horn"])
	_lay(0, AWAY)
	await _every_game_has_them_whole("the best piece waits in the shop")
	var metal: Array[Node] = _shown.carts() + _shown.mines()
	for index: int in metal.size():
		_arena.place(metal[index] as RigidBody3D, AWAY + Vector3(-2.0 * (index / 4), 0.5, 3.0 * (index % 4 + 1)),
				BodySnapshot.Move.LAID_OUT)
	var spot: Vector3 = (_shown.door().get_node(^"LockedSpot") as Node3D).global_position
	_put(CASTER, _shown.door().global_position + Vector3(0.0, 0.1, 2.5))
	_put(HOST, _shown.door().global_position + Vector3(2.0, 0.1, 2.5))
	CarryHands.of(_probe.wizard()).grab_body(_loot[2])
	await _until(func() -> bool: return _probe.own_place(CASTER).distance_to(spot) < ChaoticMagnet.REACH_M)
	await _wait(1.0)
	var before: Vector3 = _loot[1].global_position
	await _cast()
	await _shows(CASTER, "denied", "Nenhum metal solto por perto para o Ímã")
	await _wait(1.0)
	_equal([before.distance_to(spot) < 1.0, _loot[1].global_position.distance_to(before) < 0.1], [true, true],
			"from outside the shut shop the magnet reaches neither that piece nor a friend's horn")
	await _has_left(1)


## From 8 m away, with nobody in between.
func _a_mine_comes_and_springs_on_the_caster() -> void:
	var mine: RigidBody3D = _shown.mines()[0] as RigidBody3D
	_put(HOST, _lot(HOSTS_SPOT))
	_put(CASTER, _lot(HERE))
	_arena.place(mine, _lot(HERE + Vector3(0.0, 0.2, -8.0)), BodySnapshot.Move.LAID_OUT)
	await _until(func() -> bool: return _probe.own_place(CASTER).distance_to(_lot(HERE)) < SAME_PLACE_M)
	await _wait(1.0)
	await _cast()
	var fastest: float = await _fastest_until_falls(CASTER, mine)
	_equal([_off_m("mines_at", [_lot(HERE)]).max() < BESIDE_M, fastest > HIGH_SPEED], [true, true],
			"a mine comes in every game at high speed (%.1f m/s)" % fastest)
	_equal([mine.global_basis.y.is_equal_approx(Vector3.UP), _probe.count(CASTER, "tumbled", true)],
			[true, 2], "upright, and throws whoever called it")


func _fastest_until_falls(slot: int, metal: RigidBody3D) -> float:
	var fastest: float = 0.0
	var limit: int = Time.get_ticks_msec() + int(WAIT_SEC * 1000.0)
	while _probe.count(slot, "tumbled", true) < 2 and Time.get_ticks_msec() < limit:
		await physics_frame
		fastest = maxf(fastest, metal.linear_velocity.length())
	return fastest


func _cast() -> void:
	await _shows(CASTER, "prompt", "[Clique direito] " + MAGNET)
	_probe.right_click.rpc_id(_net.peer_at(CASTER))
	await _wait(0.2)


func _has_left(charges: int) -> void:
	await _shows(CASTER, "prompt", "%s ×%d" % [MAGNET, charges])


## In each game, how far the farthest of those is from its place.
func _off_m(what: String, there: Array) -> Array:
	return _probe.all_show(what).map(func(places: Array) -> float:
		return range(there.size()).map(func(index: int) -> float:
			return places[index].distance_to(there[index])).max())
