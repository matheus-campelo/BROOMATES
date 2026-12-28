class_name TrainingEnemiesPhase
extends RefCounted
## The part of local_training_check about the noises and the enemies: alone, one on the
## island goes to whoever copies a spell there. With two players it hears the second one
## run, and what the two of them carry and cast works on it. The inspector stamps whoever of
## them has the grimoire, and a pigeon steals from the second one, who takes it back.
## The mannequin and the shadow come for whichever of the two it is.
## Intent: issue #80 (the training on one PC can be played from start to end, by one and by
## two players, as M3 grows), docs/GDD.md 5.1 for the noises and each enemy,
## 3.4 for the spells and 3.5 for the toaster.

## In the open south of the parking lot.
const POST: Vector3 = Vector3(4.0, 0.05, 2.0)
const FROM_AN_ALTAR: Vector3 = Vector3(0.0, 0.1, 8.0)
const SEEN_M: float = 6.0
const NEST: NodePath = ^"Route/GeneratedModules/Module05AisleC/Nests/NestSpot1"
const RAID_SEC: float = 20.0
const BESIDE_M: float = 1.0
const BY_THE_BROOM_M: float = 4.0
const JUMP_M: float = 0.7
const STILL_M: float = 0.1
const PUSH: int = 0
const SWAP: int = 1
const STUNNED: BaseEnemy.State = BaseEnemy.State.STUNNED

var _check: RoomCheck
var _world: Node
var _arena: GreyboxArena
var _enemies: EnemySync
var _enemy: BaseEnemy


func _init(check: RoomCheck) -> void:
	_check = check
	_world = check.current_scene
	_arena = _world.get_node(^"GreyboxArena") as GreyboxArena
	_enemies = _world.get_node(^"EnemySync") as EnemySync


func the_mannequin_grabs(wizard: WizardPlayer) -> void:
	_mannequin_behind(wizard)
	await _check._until(wizard.is_tumbled, 12.0)
	_check._equal(wizard.is_tumbled(), true, "alone, the mannequin grabs and throws P1 from behind")
	_enemies.clear()
	await _check._until(func() -> bool: return not wizard.is_tumbled())


## P1 has their back to it all along.
func the_mannequin_is_held_by(p2: WizardPlayer, p1: WizardPlayer) -> void:
	_mannequin_behind(p1)
	_enemy.data.idle_s = 0.0
	_arena.place(p2, _lot(POST + Vector3(5.0, 0.0, 0.0)), BodySnapshot.Move.LAID_OUT)
	p2.facing_yaw = PI * 0.5
	await _check._ticks(60)
	var walked_m: float = _enemy.global_position.distance_to(_lot(POST))
	p2.facing_yaw = -PI * 0.5
	await _check._until(p1.is_tumbled)
	_check._equal([walked_m < STILL_M, p1.is_tumbled()], [true, true],
			"with two, it waits while P2 looks at it and throws P1 when nobody does (%.2f m)" % walked_m)
	_enemies.clear()
	await _check._until(func() -> bool: return not p1.is_tumbled())


func _mannequin_behind(wizard: WizardPlayer) -> void:
	_enemy = _enemies.add(EnemySync.Kind.MANNEQUIN, _lot(POST))
	_enemy.data = _enemy.data.duplicate() as EnemyData
	_arena.place(wizard, _lot(POST + Vector3(0.0, 0.0, 4.0)), BodySnapshot.Move.LAID_OUT)
	wizard.facing_yaw = PI


## The clock of the raid ends and that wizard is the nearest one.
func the_shadow_catches(wizard: WizardPlayer, who: String) -> void:
	(_world.get_node(^"/root/GameManager") as GameManagerNode).set(&"_storm_s", 0.5)
	var shadows: Callable = func() -> Array[Node]: return _enemies.find_children("*", "RiftShadow", false, false)
	await _check._until(func() -> bool: return not (shadows.call() as Array[Node]).is_empty())
	_arena.place(wizard, _lot(POST), BodySnapshot.Move.LAID_OUT)
	(shadows.call()[0] as Node3D).global_position = _lot(POST + Vector3(0.0, 0.0, 3.0))
	await _check._until(wizard.is_tumbled)
	var off_m: float = wizard.global_position.distance_to(_arena.get_broom_spawn_point())
	_check._equal([wizard.is_tumbled(), off_m < BY_THE_BROOM_M], [true, true],
			"%s stayed too long, and the shadow leaves them beside the broom (%.1f m)" % [who, off_m])
	await _check._until(func() -> bool: return not wizard.is_tumbled())


func waits_near(altar: SpellAltar) -> void:
	_enemy = _enemies.add(0, altar.global_position + FROM_AN_ALTAR)


func comes_to(altar: SpellAltar) -> void:
	var off_m: Callable = func() -> float:
		return _enemy.global_position.distance_to(altar.global_position)
	await _check._until(func() -> bool: return off_m.call() < FROM_AN_ALTAR.z * 0.5)
	_check._equal(off_m.call() < FROM_AN_ALTAR.z * 0.5, true,
			"alone, an enemy of the island comes to the noise of a copy (%.1f m)" % off_m.call())


func is_gone() -> void:
	_check._equal(_check.get_nodes_in_group(BaseEnemy.GROUP), [], "and is gone on the next night")


func stamps(wizard: WizardPlayer, who: String) -> void:
	_arena.place(wizard, _lot(POST + Vector3.FORWARD * SEEN_M), BodySnapshot.Move.LAID_OUT)
	await _check._ticks(10)
	NightCheck.hand_over(_arena, wizard, _world.get_node(^"Crates/Grimoire") as Grimoire)
	_enemies.add(EnemySync.Kind.INSPECTOR, _lot(POST))
	await _check._until(wizard.is_tumbled)
	_check._equal([wizard.is_tumbled(), CarryHands.of(wizard).get_held_body()], [true, null],
			"the inspector stamps %s for the grimoire, who falls over with empty hands" % who)
	_enemies.clear()
	await _check._until(func() -> bool: return not wizard.is_tumbled())


## With the keys of the second player.
func steal_from(p2: WizardPlayer) -> void:
	var nest: Vector3 = (_world.get_node(NEST) as Node3D).global_position
	var worn: WizardCosmetics = p2.get_node(^"WizardCosmetics") as WizardCosmetics
	for slot: StringName in PigeonClaws.SLOTS:
		worn.recover(slot)
	var thief: Pigeon = _enemies.add(EnemySync.Kind.PIGEON, nest) as Pigeon
	var below: Vector3 = NightCheck.floor_before(nest, _enemies)
	_arena.place(p2, below, BodySnapshot.Move.LAID_OUT)
	SpellEffect.knock_over(p2, Vector3.UP)
	NightCheck.lay_down(_arena, p2, below)
	await _check._until(func() -> bool:
		return not NightCheck.stolen_from(p2, nest).is_empty() and not p2.is_tumbled(), RAID_SEC)
	var stolen: Array[StringName] = NightCheck.stolen_from(p2, nest)
	_check._equal(stolen.size(), 1, "a pigeon has the hat or the beard of P2 in its nest")
	if not stolen.is_empty():
		await NightCheck.climb_to(_check, p2, thief, stolen[0])
		RoomCheck.press_key(KEY_COMMA, true)
		await _check._until(func() -> bool: return NightCheck.stolen_from(p2, nest).is_empty())
		RoomCheck.press_key(KEY_COMMA, false)
		_check._equal(worn.is_detached(stolen[0]), false,
				"and P2 climbs up and takes it back with their own key")
	_enemies.clear()


func play_with_two(p1: WizardPlayer, p2: WizardPlayer) -> void:
	_enemy = _enemies.add(0, _lot(POST))
	_enemy.data = _enemy.data.duplicate() as EnemyData
	_enemy.data.idle_s = INF
	await _hears_the_second_player_run(p2)
	await _is_stunned_by_their_toaster(p2)
	await _is_pushed_and_swapped(p1)
	_enemies.clear()


func _hears_the_second_player_run(p2: WizardPlayer) -> void:
	_arena.place(p2, _lot(POST + Vector3(0.0, 0.0, 3.0)), BodySnapshot.Move.LAID_OUT)
	await _check._ticks(10)
	RoomCheck.press_key(KEY_UP, true)
	await _check._ticks(20)
	var walking: BaseEnemy.State = _enemy.state
	RoomCheck.press_key(KEY_SLASH, true)
	await _check._until(func() -> bool: return _enemy.state != walking)
	RoomCheck.press_key(KEY_SLASH, false)
	RoomCheck.press_key(KEY_UP, false)
	_check._equal([walking, _enemy.state], [BaseEnemy.State.IDLE, BaseEnemy.State.INVESTIGATE],
			"with two, an enemy hears P2 run on their own keys, and not walk")


func _is_stunned_by_their_toaster(p2: WizardPlayer) -> void:
	var loot: LootSync = _world.get_node(^"LootSync") as LootSync
	loot.lay_out([load("res://data/items/cursed_toaster.tres") as ItemData])
	_enemy.put(_lot(POST))
	_arena.place(p2, _lot(POST + Vector3(0.0, 0.0, 2.5)), BodySnapshot.Move.LAID_OUT)
	_arena.place(loot.loot[0], _lot(POST + Vector3(0.0, 1.0, 1.5)), BodySnapshot.Move.LAID_OUT)
	CarryHands.of(p2).grab_body(loot.loot[0])
	await _check._ticks(10)
	RoomCheck.press_key(KEY_M, true)
	await _check._until(func() -> bool: return _enemy.state == STUNNED)
	RoomCheck.press_key(KEY_M, false)
	_check._equal(_enemy.state, STUNNED, "the toaster in P2's hands stuns it")
	CarryHands.of(p2).force_drop()
	loot.lay_out([])
	_arena.place(p2, _lot(POST + Vector3(8.0, 0.0, 5.0)),
			BodySnapshot.Move.LAID_OUT)  # out of the aim of P1


func _is_pushed_and_swapped(p1: WizardPlayer) -> void:
	var economy: EconomyManagerNode = _world.get_node(^"/root/EconomyManager") as EconomyManagerNode
	economy.pages = {&"telekinetic_push": 2, &"swap": 2}
	economy.equipped = [&"telekinetic_push", &"swap"]
	var from: Vector3 = _lot(POST + Vector3(0.0, 0.0, 5.0))
	await _cast(p1, from, PUSH)
	_check._equal(_enemy.state, STUNNED, "a push of P1 knocks it over")
	await _check._until(func() -> bool: return _enemy.state != STUNNED)
	var flew_m: float = _enemy.global_position.distance_to(_lot(POST))
	_check._equal(flew_m > 3.0, true, "and throws it away (%.1f m)" % flew_m)
	await _check.create_timer(2.0).timeout
	await _cast(p1, from, SWAP)
	var top_m: float = 0.0
	for tick: int in 30:
		await _check._ticks(1)
		top_m = maxf(top_m, _enemy.global_position.y - from.y)
	_check._equal([p1.global_position.distance_to(_lot(POST)) < BESIDE_M,
			_enemy.global_position.distance_to(from) < BESIDE_M, top_m < JUMP_M], [true, true, true],
			"and in a swap the two of them trade places, without a jump (%.1f m)" % top_m)
	economy.pages = {}
	economy.equipped = []


func _cast(p1: WizardPlayer, from: Vector3, spell: int) -> void:
	_enemy.put(_lot(POST))
	_arena.place(p1, from, BodySnapshot.Move.LAID_OUT)
	await _check._ticks(20)
	(_world.get_node(^"SpellSync") as SpellSync).request_cast.rpc_id(
			NetworkManagerNode.HOST_ID, spell, Vector3.FORWARD)
	await _check._ticks(3)


func _lot(there: Vector3) -> Vector3:
	return (_world.get_node(^"Route/Island") as Node3D).to_global(there)
