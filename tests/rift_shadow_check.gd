extends EnemyGamesCheck # seconds: 41 # green: ^RIFT SHADOW SUMMARY: [1-9][0-9]* passed, 0 failed
## Two players still on the island when the raid clock ends: the Rift Shadow comes, the same
## in every game, straight through the walls, and only light slows it down.
## Intent: docs/GDD.md 5.1 ("surge quando o relógio zera; atravessa paredes devagar forçando
## evacuação", "fugir e decolar; só pode ser atrasada com luz") and docs/ART_DIRECTION.md 3 for
## which lights: the lanterns and the cursed toaster.
## Run: godot --headless --path . --script res://tests/rift_shadow_check.gd

const GUEST: int = 1
const CHASE: BaseEnemy.State = BaseEnemy.State.CHASE
const SLOWED: BaseEnemy.State = BaseEnemy.State.STUNNED
const TOASTER: ItemData = preload("res://data/items/cursed_toaster.tres")
## In the open south of the parking lot, far from both lamps of it.
const GUESTS_SPOT: Vector3 = Vector3(0.0, 0.05, 9.0)
const HOSTS_SPOT: Vector3 = Vector3(-14.0, 0.05, 9.0)
## Beside the lamp in the east of the parking lot.
const BY_THE_LAMP: Vector3 = Vector3(17.0, 0.05, 6.0)
const WALK_MPS: float = 5.2
const LIT_SHARE: float = 0.4
const OFF_LINE_M: float = 0.2
const STILL_MPS: float = 0.05

var _shadow: RiftShadow


func _play() -> void:
	await _enter_with(2)
	await _it_comes_when_the_clock_ends()
	await _it_crosses_walls()
	await _light_slows_it()
	await _nothing_else_does()
	await _it_sends_who_it_catches_to_the_broom()
	await _it_leaves_alone_who_is_aboard()
	await _it_does_not_follow_them_home()
	await _close_room()
	_finish("RIFT SHADOW")


func _it_comes_when_the_clock_ends() -> void:
	await _moor_at_the_island()
	await _shows(GUEST, "objective", "Tempestade Arcana em 7:")
	_put(HOST, _lot(HOSTS_SPOT))
	_put(GUEST, _lot(GUESTS_SPOT))
	_equal(_shadows(), [], "nothing hunts anybody while there is time")
	_game.set(&"_storm_s", 1.0)
	await _until(func() -> bool: return _shadows().size() > 0)
	_equal(_shadows().size(), 1, "when it is over the shadow comes, once")
	_enemy = _shadows()[0] as BaseEnemy
	_shadow = _enemy as RiftShadow
	_number = _shown.enemies().number_of(_enemy)
	await _is(CHASE, "in every game")
	for slot: int in 2:
		await _shows(slot, "objective", "A tempestade chegou")
		await _shows(slot, "objective", "luz")
	await _is_heard(&"rift_whisper", "and every game hears it come")


## From inside the market to the guest in the parking lot, with a wall in between.
func _it_crosses_walls() -> void:
	var from: Vector3 = _lot(GUESTS_SPOT + Vector3(0.0, 0.0, -40.0))
	_shadow.global_position = from
	var to: Vector3 = _probe.place(GUEST)
	_equal(WinchAim.is_free(_arena.get_world_3d(), from + Vector3.UP, to + Vector3.UP, _shadow,
			WinchAim.WALL_LAYER_BIT), false, "there is a wall between it and a guest")
	var way: Array[Vector3] = []
	var start: int = Engine.get_physics_frames()
	await _until(func() -> bool:
		way.append(_shadow.global_position)
		return way[-1].distance_to(to) < 8.0, 30.0)
	var seconds: float = float(Engine.get_physics_frames() - start) / Engine.physics_ticks_per_second
	var off_m: float = way.map(func(at: Vector3) -> float:
		return at.distance_to(Geometry3D.get_closest_point_to_segment(at, from, to))).max()
	_equal([way[-1].distance_to(to) < 8.0, off_m < OFF_LINE_M], [true, true],
			"it comes straight through it (%.2f m off the line)" % off_m)
	var pace: float = way[0].distance_to(way[-1]) / seconds
	_equal(pace < WALK_MPS, true, "and slowly: whoever walks gets away (%.1f m/s)" % pace)
	# So far away again that it walks all the while: once it rests, a game that lags looks right.
	_shadow.global_position = from
	await _keeps_step("every game shows it in the same place at the same moment")


## A guest's game shows it late, and later still on a busy computer, so while it walks no spot is
## right in every game at once. Each game is held against where the host had the shadow at the
## moment which that game shows.
func _keeps_step(text: String) -> void:
	var moments: Array[float] = []
	var way: Array[Vector3] = []
	var off_m: float = INF
	var limit: int = Time.get_ticks_msec() + int(WAIT_SEC * 1000.0)
	while off_m >= ALIKE_M and Time.get_ticks_msec() < limit:
		await physics_frame
		moments.append(_probe.crew().get_clock())
		way.append(_shadow.global_position)
		off_m = _shown.all_show("enemies").map(func(seen: Dictionary) -> float:
			var here: Dictionary = seen.get(_number, {"moment": -INF})
			if here["moment"] < moments[0]:
				return INF
			return way[moments.bsearch(here["moment"], false) - 1].distance_to(here["at"])).max()
	_equal(off_m < ALIKE_M, true, "%s (%.2f m)" % [text, off_m])


func _light_slows_it() -> void:
	var dark_mps: float = await _speed_beside(GUESTS_SPOT)
	await _is(CHASE, "in the dark it goes on")
	var by_a_lamp: float = await _speed_beside(BY_THE_LAMP)
	await _is(SLOWED, "the light of a lantern slows it down in every game")
	_equal([dark_mps > 2.0, by_a_lamp < dark_mps * LIT_SHARE, by_a_lamp > STILL_MPS], [true, true, true],
			"and does not stop it (%.1f m/s, %.1f in the dark)" % [by_a_lamp, dark_mps])
	var loot: LootSync = current_scene.get_node(^"LootSync") as LootSync
	loot.lay_out([TOASTER])
	_put(GUEST, _lot(GUESTS_SPOT))
	_arena.place(loot.loot[0], _lot(GUESTS_SPOT + Vector3(0.0, 1.0, -1.0)), BodySnapshot.Move.LAID_OUT)
	await _wait(0.5)
	var crates: CrateSync = current_scene.get_node(^"CrateSync") as CrateSync
	crates.hands_for(_probe.crew().wizard_at(GUEST), PlayerHands.Act.GRAB, crates.index_of(loot.loot[0]),
			Vector3.FORWARD, 0.0)
	await _shows(GUEST, "prompt", "[F] Torrar")
	await _tap(GUEST, KEY_F)
	_shadow.global_position = _lot(GUESTS_SPOT + Vector3(0.0, 0.0, -4.0))
	await _is(SLOWED, "so does the toaster in a guest's hands")
	loot.lay_out([])
	await _is(CHASE, "for as long as it shines")


## It is no enemy that a spell can take hold of.
func _nothing_else_does() -> void:
	_put(HOST, _lot(HOSTS_SPOT))
	_shadow.global_position = _lot(HOSTS_SPOT + Vector3(0.0, 0.0, -5.0))
	await _ticks(3)
	var caught: Array = []
	for effect: Node in current_scene.get_node(^"SpellSync").find_children("*", "SpellEffect", false, false):
		caught += (effect as SpellEffect).find(_probe.wizard(), Vector3.FORWARD).filter(
				func(body: PhysicsBody3D) -> bool: return body == _shadow)
	_equal(caught, [], "no spell takes hold of it")


func _it_sends_who_it_catches_to_the_broom() -> void:
	_put(GUEST, _lot(GUESTS_SPOT))
	_shadow.global_position = _lot(GUESTS_SPOT + Vector3(0.0, 0.0, -2.5))
	await _until(func() -> bool: return _probe.count(GUEST, "tumbled", true) == 2)
	_equal([_probe.count(GUEST, "tumbled", true), _probe.count(GUEST, "hat", false)], [2, 2],
			"whoever it catches falls over without their hat, in every game")
	var broom: Vector3 = _arena.get_spawn_point(GUEST)
	await _until(func() -> bool: return _probe.count(GUEST, "tumbled", false) == 2)
	var off_m: float = _probe.place(GUEST).distance_to(broom)
	_equal(off_m < 3.0, true, "beside the broom (%.1f m)" % off_m)


func _it_leaves_alone_who_is_aboard() -> void:
	var sync: BroomSync = _probe.sync()
	for slot: int in 2:
		_put(slot, _probe.broom().global_position + Vector3(slot * 2.0 - 1.0, 0.1, 0.8))
	await _wait(0.5)
	for slot: int in 2:
		sync.act_for(_probe.crew().wizard_at(slot), SeatController.Act.BOARD, Vector3.FORWARD)
	await _until(func() -> bool: return _probe.broom().get_crew().count() == 2)
	var from: Vector3 = _probe.broom().global_position + Vector3(0.0, 0.0, 5.0)
	_shadow.global_position = from
	await _wait(RiftShadow.SATED_S + 1.0)
	_equal([_probe.broom().get_crew().count(), _shadow.global_position.distance_to(from) < ALIKE_M], [2, true],
			"it does not go for who is aboard the broom")


func _it_does_not_follow_them_home() -> void:
	_game.come_home()
	await _all_show("enemies", {}, "and is gone once they are home")


## How fast it goes for the guest there, a second after it starts from 6 m away, whatever it did
## before: it may be resting from a catch, with the guest on the ground, or on its way elsewhere.
func _speed_beside(there: Vector3) -> float:
	await _until(func() -> bool:
		return _shadow._sated_s <= 0.0 and _probe.count(GUEST, "tumbled", true) == 0)
	_put(GUEST, _lot(there))
	_shadow.global_position = _lot(there + Vector3(0.0, 0.0, -6.0))
	_shadow.velocity = Vector3.ZERO
	await _ticks(Engine.physics_ticks_per_second)
	return _shadow.velocity.length()


func _shadows() -> Array[Node]:
	return _shown.enemies().find_children("*", "RiftShadow", false, false)
