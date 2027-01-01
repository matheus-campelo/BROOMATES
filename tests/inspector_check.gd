extends NightCheck # order: 60 # green: ^INSPECTOR SUMMARY: [1-9][0-9]* passed, 0 failed
## The inspector: whom he is after, what his stamp does, how to get rid of him, and what
## the traps and the plates of the market make of an enemy.
## Intent: docs/GDD.md 5.1 ("patrulha com prancheta brilhante; persegue quem carrega
## Grimório/loot valioso e carimba apreensão: derruba tudo das mãos + tombo", "investiga o
## último ruído alto que ouvir quando não está em perseguição", and the hen against him), and
## docs/PROGRESS.md M3.7, with what M3.6, M3.9 and M3.10 left for it: a mine throws an enemy, a
## fan blows it, and it weighs on a plate and on the seesaw. And the bug that M3.7 left: nothing
## led down from the roof that the seesaw throws him onto. And the one that BROO-138 reproduced:
## Troca de Lugar left him on a roof with no way down for good, and the spell must still buy
## its caster his idle wait.
## Run: godot --headless --path . --script res://tests/inspector_check.gd

const IDLE: BaseEnemy.State = BaseEnemy.State.IDLE
const INVESTIGATE: BaseEnemy.State = BaseEnemy.State.INVESTIGATE
const CHASE: BaseEnemy.State = BaseEnemy.State.CHASE
const STUNNED: BaseEnemy.State = BaseEnemy.State.STUNNED
## In the open south of the parking lot, and what he faces from there.
const POST: Vector3 = Vector3(4.0, 0.05, 2.0)
const AHEAD: Vector3 = Vector3(4.0, 0.05, -6.0)
const BEHIND: Vector3 = Vector3(4.0, 0.05, 9.0)
const HEN: Vector3 = Vector3(10.0, 0.05, 5.0)
const LOOKS_TICKS: int = 90
const MOVED_M: float = 1.5
## The two ends of the seesaw, from it.
const LOW_END: Vector3 = Vector3(0.0, 0.3, 1.3)
const HIGH_END: Vector3 = Vector3(0.0, 1.7, -1.4)
const NEAR_M: float = 3.0
const STEP_M: float = 0.5
## Its place in SpellSync.SPELLS.
const SWAP: int = 1
const RACK_ROOM: NodePath = ^"Module07Stockroom"
const ON_ITS_RACK: Vector3 = Vector3(4.7, 2.55, 1.2)

var _inspector: Inspector
var _book: Grimoire
var _goods: Array[LootItem] = []


func _run() -> void:
	await _open_island()
	await _moor_at_the_island()
	_hasten(true)
	_book = current_scene.get_node(^"Crates/Grimoire") as Grimoire
	_loot.lay_out([load("res://data/items/golden_register.tres") as ItemData,
			load("res://data/items/expired_can.tres") as ItemData])
	_goods = _loot.loot.slice(0, 2)
	_inspector = _enemies.add(EnemySync.Kind.INSPECTOR, _lot(POST)) as Inspector
	_inspector.data = _inspector.data.duplicate() as EnemyData
	_inspector.data.idle_s = INF
	await _he_leaves_the_honest_alone()
	await _he_stamps(_book, "the grimoire")
	await _he_stamps(_goods[0], "a golden register")
	await _he_loses_who_gets_out_of_sight()
	await _the_hen_calls_him_off()
	await _traps_and_plates_work_on_him()
	await _he_comes_back_down()
	await _he_goes_home_from_where_a_swap_left_him()
	_hasten(false)
	await _close_island("INSPECTOR")


func _he_leaves_the_honest_alone() -> void:
	await _face_each_other(null, AHEAD)
	await _ticks(LOOKS_TICKS)
	_equal(_is_after_somebody(), false, "he does not go after empty hands")
	await _face_each_other(_goods[1], AHEAD)
	await _ticks(LOOKS_TICKS)
	_equal(_is_after_somebody(), false, "nor after a can that is worth little")
	await _face_each_other(_book, BEHIND)
	await _ticks(LOOKS_TICKS)
	_equal(_is_after_somebody(), false, "nor after the grimoire behind his back")


func _he_stamps(goods: SharedCrate, what: String) -> void:
	await _face_each_other(goods, AHEAD)
	await _until(func() -> bool: return _inspector.state == CHASE)
	_equal(_inspector.state, CHASE, "he goes after whoever carries %s" % what)
	await _until(_wizard.is_tumbled)
	_equal([_wizard.is_tumbled(), CarryHands.of(_wizard).get_held_body()], [true, null],
			"and stamps them: they fall over and their hands are empty")
	await _until(func() -> bool: return not _wizard.is_tumbled())
	hand_over(_arena, _wizard, goods)
	await _ticks(LOOKS_TICKS)
	_equal([_is_after_somebody(), _wizard.is_tumbled()], [false, false],
			"then he fills in the form while they pick it up again")


func _he_loses_who_gets_out_of_sight() -> void:
	await _face_each_other(_book, AHEAD)
	await _until(func() -> bool: return _inspector.state == CHASE)
	_arena.place(_wizard, _lot(POST + Vector3(0.0, 0.0, 30.0)), BodySnapshot.Move.LAID_OUT)
	await _until(func() -> bool: return _inspector.state != CHASE)
	_equal(_inspector.state != CHASE, true, "he gives up whoever he does not see any more")
	var off_m: float = _inspector.global_position.distance_to(_lot(AHEAD))
	_equal(off_m < 2.5, true, "after a look at where they were (%.1f m from it)" % off_m)


func _the_hen_calls_him_off() -> void:
	await _face_each_other(_book, AHEAD)
	await _until(func() -> bool: return _inspector.state == CHASE)
	_noise.emit_noise(_lot(HEN), 25.0, &"horn")
	_equal(_inspector.state, CHASE, "in a chase he does not listen to the horn")
	_noise.emit_noise(_lot(HEN), 15.0, &"bait")
	_equal(_inspector.state, INVESTIGATE, "but the wind-up hen calls him off even then")
	CarryHands.of(_wizard).force_drop()
	await _until(func() -> bool: return _inspector.state == IDLE)
	var off_m: float = _inspector.global_position.distance_to(_lot(HEN))
	_equal(off_m < 1.6, true, "and he goes to see her (%.1f m from her)" % off_m)


func _traps_and_plates_work_on_him() -> void:
	_arena.place(_wizard, _lot(BEHIND), BodySnapshot.Move.LAID_OUT)
	var mine: Node3D = get_nodes_in_group(&"mines")[0] as Node3D
	_inspector.put(mine.global_position + Vector3.UP)
	await _until(func() -> bool: return _inspector.state == STUNNED)
	await _until(func() -> bool: return _inspector.state == IDLE)
	var flew_m: float = -mine.to_local(_inspector.global_position).z
	_equal(flew_m > MOVED_M, true, "a mine throws him (%.1f m)" % flew_m)
	var fan: Node3D = get_nodes_in_group(&"fans")[0] as Node3D
	_inspector.put(fan.global_transform * Vector3(0.0, 0.05, -1.4))
	var blown_m: Callable = func() -> float: return -1.4 - fan.to_local(_inspector.global_position).z
	await _until(func() -> bool: return blown_m.call() > MOVED_M)
	_equal(blown_m.call() > MOVED_M, true, "a fan blows him away (%.1f m)" % blown_m.call())
	var door: WeightPlateDoor = current_scene.get_node(^"PuzzleSync/WeightPlateDoor") as WeightPlateDoor
	_equal(door.is_open(), false, "the door of the plates is shut")
	_inspector.put(door.global_transform * Vector3(-0.95, 0.15, -1.95))
	_arena.place(_wizard, door.global_transform * Vector3(0.95, 0.15, -1.95),
			BodySnapshot.Move.LAID_OUT)
	await _until(door.is_open)
	_equal(door.is_open(), true, "and with him on a plate and a wizard on the other it opens")
	var seesaw: LaunchSeesaw = current_scene.get_node(^"PuzzleSync/LaunchSeesaw") as LaunchSeesaw
	_inspector.put(seesaw.global_transform * LOW_END)
	_arena.place(_wizard, seesaw.global_transform * HIGH_END, BodySnapshot.Move.LAID_OUT)
	await _until(func() -> bool: return _inspector.state == STUNNED)
	await _until(func() -> bool: return _inspector.state == IDLE)
	var off_m: float = _inspector.global_position.distance_to(seesaw.landing)
	_equal(off_m < NEAR_M, true, "the seesaw throws him up to the high altar (%.1f m from it)" % off_m)


## From where the seesaw threw him, on his usual rounds and with no noise to call him.
func _he_comes_back_down() -> void:
	var seesaw: Node3D = current_scene.get_node(^"PuzzleSync/LaunchSeesaw") as Node3D
	_inspector.data = load("res://data/enemies/inspector.tres") as EnemyData
	var is_down: Callable = func() -> bool:
		return _inspector.is_on_floor() and seesaw.to_local(_inspector.global_position).y < STEP_M
	await _until(is_down)
	var off_m: float = _inspector.global_position.distance_to(seesaw.global_position)
	_equal([is_down.call(), off_m < NEAR_M], [true, true],
			"and he comes back down through the torn roof (%.1f m from the seesaw)" % off_m)


## A real cast, whose noise is right where he lands, from one spot of a roof to another.
func _he_goes_home_from_where_a_swap_left_him() -> void:
	var economy: EconomyManagerNode = root.get_node(^"EconomyManager") as EconomyManagerNode
	economy.pages = {&"swap": 4}
	economy.equipped = [&"swap"]
	var roof: Vector3 = NightCheck.roof_spot(_route)
	_arena.place(_wizard, roof, BodySnapshot.Move.LAID_OUT)
	_inspector.put(roof + Vector3(0.0, 0.0, -3.0))
	await _ticks(10)
	(current_scene.get_node(^"SpellSync") as SpellSync).request_cast.rpc_id(NetworkManagerNode.HOST_ID,
			SWAP, (AimRing.middle_of(_inspector) - Winch.eye_of(_wizard)).normalized())
	await _until(func() -> bool: return _inspector.global_position.distance_to(roof) < 1.0)
	_arena.place(_wizard, _lot(BEHIND), BodySnapshot.Move.LAID_OUT)
	await _ticks(roundi(_inspector.data.idle_s * 30.0))
	_equal(NightCheck.is_up(_route, _inspector), true, "a swap leaves him on the roof for a while")
	await _until(func() -> bool: return not NightCheck.is_up(_route, _inspector))
	_equal(NightCheck.is_up(_route, _inspector), false, "and then he goes home")
	var rack: Vector3 = (_route.island_builder.get_node(RACK_ROOM) as Node3D).to_global(ON_ITS_RACK)
	_inspector.put(rack)
	await _until(func() -> bool: return not NightCheck.is_up(_route, _inspector))
	_equal(NightCheck.is_up(_route, _inspector), false, "and from a rack, which a path claims he can leave")


func _is_after_somebody() -> bool:
	return _inspector.state in [CHASE, BaseEnemy.State.ATTACK]


## The wizard with that in hands, and the inspector at his post, who has seen nothing yet.
func _face_each_other(goods: SharedCrate, there: Vector3) -> void:
	CarryHands.of(_wizard).force_drop()
	_arena.place(_wizard, _lot(there), BodySnapshot.Move.LAID_OUT)
	await _ticks(10)
	if goods != null:
		hand_over(_arena, _wizard, goods)
	_inspector.put(_lot(POST))
	_inspector.rotation = Vector3.ZERO
	_inspector._form_s = 0.0
