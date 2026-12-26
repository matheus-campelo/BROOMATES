extends SpellGamesCheck
## Two players and then a third with enemies on the island of the night: the host moves
## them, every game shows them alike, and a guest casts the four spells at one.
## Intent: docs/GDD.md 8 ("host simula vassoura, guincho (mola), Grimório, itens, acessórios
## soltos, inimigos e economia"), 5.1 (they go to a noise), 3.4 for the spells, and 3.5 with
## docs/CONTRACTS.md 7.10 for the toaster ("atordoa inimigo pequeno", for 3 s up to 4 m away).
## Run: godot --headless --path . --script res://tests/enemy_sync_check.gd

## In the open south of the parking lot, on the way from one altar to nowhere.
const POST: Vector3 = Vector3(4.0, 0.05, 2.0)
const CASTERS_SPOT: Vector3 = Vector3(4.0, 0.05, 7.0)
const HOSTS_SPOT: Vector3 = Vector3(9.0, 0.05, 8.0)
const FAR_NOISE: Vector3 = Vector3(-6.0, 0.05, 7.0)
const IDLE: BaseEnemy.State = BaseEnemy.State.IDLE
const INVESTIGATE: BaseEnemy.State = BaseEnemy.State.INVESTIGATE
const STUNNED: BaseEnemy.State = BaseEnemy.State.STUNNED
const TOASTER: ItemData = preload("res://data/items/cursed_toaster.tres")
## A guest sees everything a tenth of a second late, and it hurries at 5 m/s.
const WALKING_ALIKE_M: float = 1.0
const ALIKE_M: float = 0.2
## On the caster's own computer the enemy is still there for a tenth of a second.
const BESIDE_M: float = 1.0

var _shown: EnemyProbe
var _arena: GreyboxArena
var _enemy: BaseEnemy
var _number: int
## [what, radius] of each spell that was heard.
var _heard: Array[Array] = []


func _new_probe() -> WinchProbe:
	_shown = EnemyProbe.new()
	return _shown


func _play() -> void:
	await _enter_with(2)
	_arena = current_scene.get_node(^"GreyboxArena") as GreyboxArena
	(root.get_node(^"NoiseSystem") as NoiseSystemNode).noise_emitted.connect(_write_down_spells)
	_give_every_spell()
	await _every_game_shows_it()
	await _it_walks_to_a_noise_alike()
	await _the_toaster_stuns_only_small_ones()
	await _a_push_throws_it()
	await _a_swap_trades_places_with_it()
	await _it_floats_for_six_seconds()
	await _a_cart_runs_it_over()
	_equal(_heard, [[&"telekinetic_push", 8.0], [&"swap", 6.0], [&"unstable_levitation", 4.0],
			[&"chaotic_magnet", 10.0]], "each spell was heard once, from its own distance")
	await _it_comes_back_from_a_fall()
	await _who_enters_later_sees_it()
	await _a_new_night_starts_without_it()
	await _close_room()
	_finish("ENEMY SYNC")


func _write_down_spells(_from: Vector3, radius: float, tag: StringName) -> void:
	if SpellSync.SPELLS.any(func(spell: SpellData) -> bool: return spell.id == tag):
		_heard.append([tag, radius])


func _give_every_spell() -> void:
	for spell: SpellData in SpellSync.SPELLS:
		_economy.pages[spell.id] = 2
		_economy.equipped.append(spell.id)


func _every_game_shows_it() -> void:
	_put(CASTER, _lot(CASTERS_SPOT))
	_put(HOST, _lot(HOSTS_SPOT))
	_enemy = _add_enemy(POST)
	_number = _shown.enemies().number_of(_enemy)
	await _is_at(_lot(POST), "an enemy of the host's stands in the same place in every game")


func _it_walks_to_a_noise_alike() -> void:
	_enemy.hear_noise(_lot(FAR_NOISE), 1.0, &"horn")
	await _is(INVESTIGATE, "it goes to a noise in every game")
	await _until(func() -> bool: return _enemy.global_position.distance_to(_lot(POST)) > 4.0)
	var apart_m: float = _farthest_from(_enemy.global_position)
	_equal(apart_m < WALKING_ALIKE_M, true, "no game shows it far from the host's (%.2f m)" % apart_m)
	await _is(IDLE, "and stops there")
	await _is_at(_enemy.global_position, "in the same place in every game")


## The big one stands beside it.
func _the_toaster_stuns_only_small_ones() -> void:
	var loot: LootSync = current_scene.get_node(^"LootSync") as LootSync
	loot.lay_out([TOASTER])
	var big: BaseEnemy = _add_enemy(FAR_NOISE + Vector3(1.5, 0.0, 0.0))
	big.data.is_small = false
	var number_of_big: int = _shown.enemies().number_of(big)
	_put(HOST, _enemy.global_position + Vector3(0.0, 0.0, 2.5))
	_arena.place_body(loot.loot[0], _enemy.global_position + Vector3(0.0, 1.0, 1.5))
	CarryHands.of(_probe.wizard()).grab_body(loot.loot[0])
	await _shows(HOST, "prompt", "[F] Torrar")
	await _tap(HOST, KEY_F)
	await _is(STUNNED, "the pop of the toaster stuns a small enemy in every game")
	var start: int = Engine.get_physics_frames()
	_equal(_shown.all_show_of(number_of_big, "state").has(STUNNED), false, "but not a big one beside it")
	await _until(func() -> bool: return _enemy.state != STUNNED)
	var seconds: float = float(Engine.get_physics_frames() - start) / Engine.physics_ticks_per_second
	_equal(absf(seconds - 3.0) < 0.4, true, "for 3 s (%.2f)" % seconds)
	CarryHands.of(_probe.wizard()).force_drop()
	loot.lay_out([])
	big.put(_lot(POST + Vector3(14.0, 0.0, 0.0)))
	_put(HOST, _lot(HOSTS_SPOT))


func _a_push_throws_it() -> void:
	await _stand_ready()
	await _cast(PUSH)
	await _is(STUNNED, "a push knocks it over in every game")
	await _is(IDLE, "for a while")
	_equal(_enemy.global_position.z < _lot(POST).z - 3.0, true,
			"and throws it away (%.1f m)" % (_lot(POST).z - _enemy.global_position.z))


func _a_swap_trades_places_with_it() -> void:
	await _tap(CASTER, KEY_R)
	await _stand_ready()
	await _cast(SWAP)
	await _until(func() -> bool: return _probe.place(CASTER).distance_to(_lot(POST)) < BESIDE_M)
	var off_m: float = _probe.place(CASTER).distance_to(_lot(POST))
	_equal(off_m < BESIDE_M, true, "a swap puts the caster where it was (%.2f m)" % off_m)
	await _is_at(_lot(CASTERS_SPOT), "and it where the caster was, in every game")


func _it_floats_for_six_seconds() -> void:
	await _tap(CASTER, KEY_R)
	await _stand_ready()
	await _cast(FLOAT + " ×")
	await _all_show_of("floats", true, "it floats in every game")
	var highest: float = 0.0
	for tick: int in Engine.physics_ticks_per_second:
		await physics_frame
		highest = maxf(highest, _enemy.global_position.y - _lot(POST).y)
	_equal([highest > 1.5, _enemy.state], [true, STUNNED], "and helpless (%.1f m up)" % highest)
	await _all_show_of("floats", false, "until it wears off")
	await _is(IDLE, "and it is up again")


## It waits 9 m from the caster with the enemy in between.
func _a_cart_runs_it_over() -> void:
	await _tap(CASTER, KEY_R)
	for cart: Node in get_nodes_in_group(LootSync.CARTS):
		_arena.place_body(cart as RigidBody3D, _lot(Vector3(-8.0, 0.5, -4.0 + 3.0 * (cart.get_index() % 4))))
	_arena.place_body(get_first_node_in_group(LootSync.CARTS) as RigidBody3D,
			_lot(CASTERS_SPOT + Vector3(0.0, 0.5, -9.0)))
	await _stand_ready()
	await _cast(MAGNET)
	await _is(STUNNED, "a cart that comes to the magnet runs it over in every game")


func _it_comes_back_from_a_fall() -> void:
	_enemy.put(_lot(POST) + Vector3.DOWN * 5.0)
	await _until(func() -> bool: return _farthest_from(_lot(POST)) > 5.0)
	await _is_at(_lot(POST), "one that falls off the island is back at its post in every game")


func _who_enters_later_sees_it() -> void:
	await _enter_with(3)
	await _is_at(_enemy.global_position, "who enters later sees it where it is")
	_equal(_probe.all_show("enemies").map(func(seen: Dictionary) -> int: return seen.size()),
			_in_each_game(2), "and the other one too")


func _a_new_night_starts_without_it() -> void:
	_game.start_night(1, 2)
	await _all_show("enemies", {}, "a new night starts without the enemies of the last one")


## It waits where it is until something happens to it.
func _add_enemy(there: Vector3) -> BaseEnemy:
	var enemy: BaseEnemy = _shown.enemies().add(0, _lot(there))
	enemy.data = enemy.data.duplicate() as EnemyData
	enemy.data.idle_s = INF
	return enemy


## The enemy at its post and the caster looking at it from five metres.
func _stand_ready() -> void:
	_enemy.put(_lot(POST))
	_put(CASTER, _lot(CASTERS_SPOT))
	await _until(func() -> bool:
		return _probe.own_place(CASTER).distance_to(_lot(CASTERS_SPOT)) < 0.5)
	await _aim_at_place(CASTER, _lot(POST) + Vector3.UP * 0.9)


func _is(state: BaseEnemy.State, text: String) -> void:
	await _all_show_of("state", state, text)


func _all_show_of(what: String, value: Variant, text: String) -> void:
	await _until(func() -> bool: return _shown.all_show_of(_number, what) == _in_each_game(value))
	_equal(_shown.all_show_of(_number, what), _in_each_game(value), text)


func _is_at(there: Vector3, text: String) -> void:
	await _until(func() -> bool: return _farthest_from(there) < ALIKE_M)
	var off_m: float = _farthest_from(there)
	_equal(off_m < ALIKE_M, true, "%s (%.2f m)" % [text, off_m])


## In the game that shows it farthest from there.
func _farthest_from(there: Vector3) -> float:
	return _shown.all_show_of(_number, "at").map(func(at: Variant) -> float:
		return INF if at == null else (at as Vector3).distance_to(there)).max()


func _lot(there: Vector3) -> Vector3:
	return (current_scene.get_node(^"Route/Island") as Node3D).to_global(there)
