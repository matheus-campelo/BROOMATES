extends RoomCheck
## One game, a host with no guests as in the training on one PC: how far each noise goes,
## how it fades, and what an enemy makes of it, up to the farthest room of three islands and
## past what is in its way there.
## Intent: docs/GDD.md 5.1 ("eventos sonoros emitem um pulso com raio por fonte", with the
## radii, and "investiga o pulso mais recente dentro do alcance se não estiver perseguindo"),
## the hen that lures (3.2), and docs/PROGRESS.md M3.6 ("teste headless cobre alcance e
## atenuação").
## Run: godot --headless --path . --script res://tests/noise_check.gd

const ONLINE_PATH: String = "res://scenes/main/online_world.tscn"
## Open ground in the parking lot, away from the altars, and where a piece of loot falls.
const LOT: Vector3 = Vector3(4.0, 0.05, 7.0)
const DROP: Vector3 = Vector3(-4.0, 4.0, 4.0)
const ARRIVED_M: float = 1.6
const ROOM: int = 7
## Enemies walk by the time of the game, so the long way to the last room runs faster, and a
## slow computer gets as many ticks for it as a fast one.
const HASTE: int = 4
const LONGEST_WALK_TICKS: int = 4000
const LONGEST_WALK_SEC: float = 90.0

var _noise: NoiseSystemNode
var _game: GameManagerNode
var _arena: GreyboxArena
var _route: Route
var _broom: Broom
var _wizard: WizardPlayer
var _enemies: EnemySync
## [what, radius] of each noise, one after the other.
var _noises: Array[Array] = []


## Somebody who listens, and writes down how loud it was.
class Ear extends Node3D:
	var heard: Array[float] = []

	func _init() -> void:
		add_to_group(NoiseSystemNode.LISTENERS)

	func hear_noise(_origin: Vector3, loudness: float, _source_tag: StringName) -> void:
		heard.append(snappedf(loudness, 0.01))


func _run() -> void:
	var net: NetworkManagerNode = root.get_node(^"NetworkManager") as NetworkManagerNode
	net.start_local_training()
	change_scene_to_file(ONLINE_PATH)
	await _until(func() -> bool: return current_scene != null and net.playing)
	net.world_seed = ROOM
	_noise = root.get_node(^"NoiseSystem") as NoiseSystemNode
	_game = root.get_node(^"GameManager") as GameManagerNode
	_arena = current_scene.get_node(^"GreyboxArena") as GreyboxArena
	_route = current_scene.get_node(^"Route") as Route
	_broom = current_scene.get_node(^"Broom") as Broom
	_wizard = current_scene.get_node(^"WizardPlayer") as WizardPlayer
	_enemies = current_scene.get_node(^"EnemySync") as EnemySync
	_noise.noise_emitted.connect(func(_from: Vector3, radius: float, tag: StringName) -> void:
		_noises.append([tag, radius]))
	_it_fades_and_stops_at_its_radius()
	await _the_broom_makes_its_noises()
	await _what_breaks_is_heard()
	await _a_copy_is_heard_until_it_is_done()
	await _only_who_runs_is_heard()
	await _an_enemy_goes_to_the_last_noise()
	for night: int in [1, 2, 3]:
		await _enemies_reach_every_room(night)
	await _enemies_get_by_in_an_aisle()
	net.leave_room()
	await _ticks(3)
	_finish("NOISE")


func _it_fades_and_stops_at_its_radius() -> void:
	var ears: Array[Ear] = []
	for metres: float in [0.0, 5.0, 9.9, 10.1]:
		var ear: Ear = Ear.new()
		ear.position = Vector3(metres, 0.0, 0.0)
		root.add_child(ear)
		ears.append(ear)
	_noise.emit_noise(Vector3.ZERO, 10.0, &"toaster")
	_equal(ears.map(func(ear: Ear) -> Array: return ear.heard), [[1.0], [0.5], [0.01], []],
			"a noise of 10 m is loudest at its source, half as loud at 5 m and nothing past 10 m")
	for ear: Ear in ears:
		ear.free()


func _the_broom_makes_its_noises() -> void:
	_noises.clear()
	_broom.get_horn().blow()
	_broom.get_horn().blow()
	_equal(_noises, [[&"horn", 25.0]], "the Arcane Horn is heard from 25 m, once per breath")
	_noises.clear()
	var launcher: BaitLauncher = current_scene.get_node(^"BroomSync").find_children(
			"*", "BaitLauncher", false, false)[0] as BaitLauncher
	launcher.throw(_wizard, Vector3.RIGHT, _broom)
	await _until(func() -> bool: return _noises.size() == 2)
	_equal(_noises, [[&"bait", 15.0], [&"bait", 15.0]], "the wind-up hen each time it squawks")
	await _until(func() -> bool: return not launcher.is_out(), _broom.data.bait_life_s + 2.0)


func _what_breaks_is_heard() -> void:
	var loot: LootSync = current_scene.get_node(^"LootSync") as LootSync
	loot.lay_out([load("res://data/items/golden_monitor.tres") as ItemData])
	await _ticks(3)
	_noises.clear()
	_arena.place_body(loot.loot[0], _lot(DROP))
	await _until(func() -> bool: return not _noises.is_empty())
	_equal(_noises.slice(0, 1), [[&"golden_monitor", 15.0]], "what falls and breaks, from 15 m")


func _a_copy_is_heard_until_it_is_done() -> void:
	var book: Grimoire = current_scene.get_node(^"Crates/Grimoire") as Grimoire
	var altar: SpellAltar = get_nodes_in_group(SpellAltar.GROUP)[0] as SpellAltar
	_arena.place_wizard(_wizard, altar.global_position + Vector3(0.0, 0.1, 1.9))
	CarryHands.of(_wizard).grab_body(book)
	_noises.clear()
	await _until(func() -> bool: return altar.state == SpellAltar.State.DARK)
	var heard: Array[Array] = _noises.duplicate()
	await _ticks(Engine.physics_ticks_per_second)
	_equal([heard.count([&"copying", 10.0]) == heard.size(), heard.size() in [5, 6, 7],
			_noises.size() - heard.size()], [true, true, 0],
			"a copy of 3 s is heard from 10 m twice a second, and then no more (%d)" % heard.size())
	CarryHands.of(_wizard).force_drop()


func _only_who_runs_is_heard() -> void:
	_arena.place_wizard(_wizard, _lot(LOT))
	await _ticks(10)
	_noises.clear()
	press_key(KEY_W, true)
	await _until(func() -> bool: return _flat_speed() > 5.0)
	await _ticks(20)
	_equal(_noises, [], "whoever walks makes no noise")
	press_key(KEY_SHIFT, true)
	await _until(func() -> bool: return not _noises.is_empty())
	press_key(KEY_SHIFT, false)
	press_key(KEY_W, false)
	_equal(_noises, [[&"sprint", 6.0]], "and whoever runs is heard from 6 m")
	await _until(func() -> bool: return _flat_speed() < 0.1)


func _an_enemy_goes_to_the_last_noise() -> void:
	var enemy: BaseEnemy = _enemies.add(0, _lot(LOT))
	var first: Vector3 = _lot(LOT + Vector3(-9.0, 0.0, 3.0))
	var last: Vector3 = _lot(LOT + Vector3(6.0, 0.0, 5.0))
	await _until(func() -> bool: return enemy.is_on_floor())
	_noise.emit_noise(first, 9.0, &"truck_horn")
	_equal(enemy.state, BaseEnemy.State.IDLE, "a noise that does not get there changes nothing")
	_noise.emit_noise(first, 25.0, &"truck_horn")
	_equal(enemy.state, BaseEnemy.State.INVESTIGATE, "one that does sends the enemy to see")
	var crate: SharedCrate = current_scene.get_node(^"Crates/PadCrate") as SharedCrate
	var from: Vector3 = enemy.global_position
	_arena.place_body(crate, from.lerp(last, 0.7) + Vector3.UP * 0.55, Basis.looking_at(last - from))
	_arena.place_wizard(_wizard, from.lerp(last, 0.35))
	_noise.emit_noise(last, 15.0, &"golden_monitor")
	await _until(func() -> bool: return enemy.state == BaseEnemy.State.IDLE, LONGEST_WALK_SEC)
	var off_m: float = enemy.global_position.distance_to(last)
	_equal(off_m < ARRIVED_M, true,
			"it goes to the last one it heard, past a wizard and a crate in its way (%.1f m from it)" % off_m)
	await _until(func() -> bool: return enemy.state == BaseEnemy.State.PATROL)
	_equal(enemy.state, BaseEnemy.State.PATROL, "with nothing there, it goes back to its rounds")
	enemy._enter(BaseEnemy.State.CHASE)
	_noise.emit_noise(last, 25.0, &"horn")
	_equal(enemy.state, BaseEnemy.State.CHASE, "one that is after somebody does not listen")


## One for each room, all from the parking lot, on foot and by the doors of that night, as near
## to the altar as whoever copies there, with its loot, carts and traps lying around. The vault
## office stays shut (CONTRACTS 7.14).
func _enemies_reach_every_room(night: int) -> void:
	_game.start_night(1, night)
	_equal(get_nodes_in_group(BaseEnemy.GROUP).all(func(enemy: Node) -> bool:
		return enemy.is_queued_for_deletion()), true, "night %d starts without an enemy" % night)
	Engine.time_scale = HASTE
	Engine.physics_ticks_per_second *= HASTE
	var off_m: Dictionary[StringName, float] = {}
	var walkers: Array[BaseEnemy] = []
	var goals: Array[Vector3] = []
	for room: Node3D in _route.island_builder.built_modules:
		var enemy: BaseEnemy = _enemies.add(0, _lot(LOT + Vector3(off_m.size() * 1.2 - 5.0, 0.0, 0.0)))
		off_m[room.name] = INF
		var goal: Vector3 = (room.get_node(^"Altars/Altar") as SpellAltar).global_position
		enemy.state_changed.connect(func(state: BaseEnemy.State) -> void:
			if state == BaseEnemy.State.IDLE:
				off_m[room.name] = minf(off_m[room.name], enemy.global_position.distance_to(goal)))
		walkers.append(enemy)
		goals.append(goal)
	await _until(func() -> bool: return walkers.all(func(enemy: BaseEnemy) -> bool:
		return enemy.is_on_floor()))
	for index: int in walkers.size():
		walkers[index].hear_noise(goals[index], 1.0, &"horn")
	var last_tick: int = Engine.get_physics_frames() + LONGEST_WALK_TICKS
	await _until(func() -> bool: return (off_m.values().max() < SpellAltar.REACH_M
			or Engine.get_physics_frames() > last_tick), LONGEST_WALK_SEC)
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second /= HASTE
	_equal(off_m.keys().filter(func(room: StringName) -> bool:
		return off_m[room] > SpellAltar.REACH_M), [&"Module09ManagerOffice"],
			"night %d: an enemy walks from the lot to the altar of any room but the shut one" % night)


## Around the end of the shelves of an aisle, and between them and the wall, 1.5 m apart.
func _enemies_get_by_in_an_aisle() -> void:
	_enemies.clear()
	var loot: LootSync = current_scene.get_node(^"LootSync") as LootSync
	var room: Node3D = _route.island_builder.get_node(^"Module03AisleA") as Node3D
	var north: Vector3 = room.to_global(Vector3(-5.8, 0.05, -3.0))
	var south: Vector3 = room.to_global(Vector3(-5.8, 0.05, 5.0))
	var one: BaseEnemy = _enemies.add(0, room.to_global(Vector3(-3.0, 0.05, -3.0)))
	loot.lay_out([load("res://data/items/golden_monitor.tres") as ItemData])
	await _ticks(10)
	one.hear_noise(north, 1.0, &"copying")
	await _ticks(2)
	_arena.place_wizard(_wizard, one._agent.get_current_navigation_path()[1])
	_equal(await _far_from([one], [north]), [], "an enemy gets by a wizard who stands where it turns")
	_arena.place_body(loot.loot[0], room.to_global(Vector3(-5.8, 0.6, -1.0)))
	await _ticks(30)
	one.hear_noise(south, 1.0, &"copying")
	_equal(await _far_from([one], [south]), [], "between the shelves it takes along a monitor in its way")
	var can: ItemData = load("res://data/items/expired_can.tres") as ItemData
	loot.lay_out([can])
	_arena.place_body(loot.loot[0], room.to_global(Vector3(-5.8, 0.3, 0.0)))
	var other: BaseEnemy = _enemies.add(0, north)
	await _ticks(60)
	loot.loot[0].linear_velocity = 3.0 * room.global_basis.z
	one.hear_noise(north, 1.0, &"copying")
	other.hear_noise(south, 1.0, &"copying")
	_equal(await _far_from([one, other], [north, south]), [], "and two of them get by each other")
	_equal(loot.loot[0].worth(), can.base_value, "without breaking a can that rolled at them")
	var beyond: Vector3 = _lot(Vector3(19.4, 0.05, -32.2))
	one.put(_lot(Vector3(21.2, 0.05, -36.3)))
	one.hear_noise(beyond, 0.0, &"copying")
	_equal(await _far_from([one], [beyond]), [], "nor does one fall into the void where it turns")


## Those of them that stopped somewhere else.
func _far_from(walkers: Array[BaseEnemy], goals: Array[Vector3]) -> Array[BaseEnemy]:
	await _until(func() -> bool: return walkers.all(func(enemy: BaseEnemy) -> bool:
		return enemy.state == BaseEnemy.State.IDLE), LONGEST_WALK_SEC)
	return walkers.filter(func(enemy: BaseEnemy) -> bool:
		return enemy.global_position.distance_to(goals[walkers.find(enemy)]) > ARRIVED_M)


func _flat_speed() -> float:
	return Vector2(_wizard.velocity.x, _wizard.velocity.z).length()


func _lot(there: Vector3) -> Vector3:
	return _route.island.to_global(there)
