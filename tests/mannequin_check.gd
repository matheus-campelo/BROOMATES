extends EnemyGamesCheck # seconds: 35 # green: ^MANNEQUIN SUMMARY: [1-9][0-9]* passed, 0 failed
## Two players and the shop mannequin on the island of the night: only the eyes of a head
## freeze it, in every game alike, and whoever it reaches from behind is grabbed and thrown.
## Intent: docs/GDD.md 5.1 ("imóvel enquanto qualquer mago tiver linha de visão direta da
## cabeça até ele", "cone de encarada de ~100°, até 35m", "o frustum da câmera não congela",
## "move-se rápido com som seco de plástico, para atrás do jogador e aplica agarre de susto +
## arremesso", "de verdade andando de costas"), and docs/CONTRACTS.md 1 for the glass. And
## BROO-138: left on a roof by Troca de Lugar, it gets down even with a wizard near its post.
## Run: godot --headless --path . --script res://tests/mannequin_check.gd

const GUEST: int = 1
const IDLE: BaseEnemy.State = BaseEnemy.State.IDLE
const CHASE: BaseEnemy.State = BaseEnemy.State.CHASE
const ATTACK: BaseEnemy.State = BaseEnemy.State.ATTACK
## In the open south of the parking lot. The host's wizard is out of its reach there.
const POST: Vector3 = Vector3(4.0, 0.05, 1.0)
const GUESTS_SPOT: Vector3 = Vector3(4.0, 0.05, 8.0)
const HOSTS_SPOT: Vector3 = Vector3(-15.0, 0.05, 9.0)
const FARTHER: Vector3 = Vector3(0.0, 0.0, 9.0)
## One end of the longest free line of the parking lot, along its south.
const WEST_END: Vector3 = Vector3(-18.0, 0.05, 9.0)
const EYES_M: float = 1.2
## A wizard walks at 5.2 m/s, which takes them this far while it holds them, if it does not.
const HELD_M: float = 0.8
const THROWN_M: float = 3.0
const BACKWARDS_M: float = 4.0
const STILL_M: float = 0.02


func _play() -> void:
	await _enter_with(2)
	_put(HOST, _lot(HOSTS_SPOT))
	_put(GUEST, _lot(GUESTS_SPOT))
	_enemy = _shown.enemies().add(EnemySync.Kind.MANNEQUIN, _lot(POST))
	_number = _shown.enemies().number_of(_enemy)
	await _the_head_sees_and_not_the_camera()
	await _it_comes_from_behind_and_throws()
	await _a_friend_who_looks_makes_it_let_go()
	await _walking_backwards_holds_it()
	await _it_gets_off_a_roof()
	await _close_room()
	_finish("MANNEQUIN")


## Every case is read on the host, which is who decides, with its own wizard's eyes.
func _the_head_sees_and_not_the_camera() -> void:
	_enemy.set_physics_process(false)
	var sees: Callable = func() -> bool: return HeadSight.sees(_probe.wizard(), _enemy)
	for case: Array in [[0.0, 34.0, true], [0.0, 36.0, false], [48.0, 8.0, true], [52.0, 8.0, false],
			[-48.0, 8.0, true], [-52.0, 8.0, false], [180.0, 8.0, false]]:
		_enemy.global_position = _lot(WEST_END + Vector3.RIGHT * case[1])
		_put(HOST, _lot(WEST_END))
		await _ticks(3)
		_shown.turn_to(_enemy.global_position)
		_probe.wizard().facing_yaw += deg_to_rad(case[0])
		_probe.look_at(_enemy.global_position)
		_equal(sees.call(), case[2], "with the camera on it, a head turned %d degrees away %s it from %d m" % [
				case[0], "sees" if case[2] else "does not see", case[1]])
	await _what_stands_between(sees)
	_put(HOST, _lot(HOSTS_SPOT))
	_enemy.set_physics_process(true)


func _what_stands_between(sees: Callable) -> void:
	_enemy.global_position = _lot(WEST_END + Vector3.RIGHT * 8.0)
	_shown.turn_to(_enemy.global_position)
	var between: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(0.2, 6.0, 6.0)
	between.add_child(shape)
	between.position = _lot(WEST_END + Vector3.RIGHT * 4.0)
	current_scene.add_child(between)
	for layers: int in [1, 513]:
		between.collision_layer = layers
		await _ticks(3)
		_equal(sees.call(), layers == 1, "through %s" % ("glass, yes" if layers == 1 else "a wall, no"))
	between.free()
	_probe.wizard().trigger_tumble(Vector3.UP, 0.5, false)
	_equal(sees.call(), false, "whoever lies on the ground sees nothing")
	await _until(func() -> bool: return not _probe.wizard().is_tumbled())
	_equal(sees.call(), true, "and sees again while they get up")


func _it_comes_from_behind_and_throws() -> void:
	_stands_at_post()
	await _put_facing(GUEST, _lot(GUESTS_SPOT), _lot(GUESTS_SPOT + FARTHER))
	await _aim_at_place(GUEST, _lot(POST) + Vector3.UP * EYES_M)
	_stands_at_post()
	await _is(IDLE, "it rests for a while")
	await _is(CHASE, "with only the camera of a guest on it, it goes for them in every game")
	await _is(ATTACK, "and grabs them from behind")
	var held_at: Vector3 = _probe.own_place(GUEST)
	for key: Key in [KEY_W, KEY_D]:  # turns them half towards it, and walks past it
		_press(GUEST, key, true)
	await _until(func() -> bool: return _enemy.state != ATTACK)
	for key: Key in [KEY_W, KEY_D]:
		_press(GUEST, key, false)
	var got_m: float = _probe.own_place(GUEST).distance_to(held_at)
	_equal(got_m < HELD_M, true, "nobody turns around or walks out of its hands (%.1f m)" % got_m)
	await _until(func() -> bool: return _probe.count(GUEST, "tumbled", true) == 2)
	_equal([_probe.count(GUEST, "tumbled", true), _probe.count(GUEST, "hat", false)], [2, 2],
			"it throws them to the ground, without their hat, in every game")
	await _until(func() -> bool: return _probe.count(GUEST, "tumbled", false) == 2)
	var flew_m: float = _probe.place(GUEST).distance_to(held_at)
	_equal(flew_m > THROWN_M, true, "and away (%.1f m)" % flew_m)
	await _is_heard(&"mannequin_step", "every game hears its dry steps")
	await _is_heard(&"mannequin_grab", "and the scare")


func _a_friend_who_looks_makes_it_let_go() -> void:
	_stands_at_post()
	await _put_facing(GUEST, _lot(GUESTS_SPOT), _lot(GUESTS_SPOT + FARTHER))
	await _put_facing(HOST, _lot(HOSTS_SPOT), _lot(HOSTS_SPOT + Vector3.LEFT))
	_stands_at_post()
	await _until(func() -> bool: return _enemy.state == ATTACK)
	_shown.turn_to(_enemy.global_position)
	await _is(CHASE, "a friend who looks at it from afar makes it let go")
	var there: Vector3 = _enemy.global_position
	for tick: int in 60:
		_enemy.push = Vector3.RIGHT * IndustrialFan.NEAR_PUSH
		await _ticks(1)
	await _is_at(_enemy.global_position, "and it stands like that in every game")
	_equal([_enemy.global_position.distance_to(there) < STILL_M, _probe.count(GUEST, "tumbled", false)],
			[true, 2], "while they look, even in the wind of a fan, and it throws nobody")


## With the real keys: the camera stays on it, and S walks away from it.
func _walking_backwards_holds_it() -> void:
	_stands_at_post()
	await _put_facing(HOST, _lot(HOSTS_SPOT), _lot(HOSTS_SPOT + Vector3.LEFT))
	await _put_facing(GUEST, _lot(GUESTS_SPOT), _lot(POST))
	await _aim_at_place(GUEST, _lot(POST) + Vector3.UP * EYES_M)
	_stands_at_post()
	_enemy.data.idle_s = 0.0
	await _wait(0.5)
	_press(GUEST, KEY_S, true)
	await _until(func() -> bool: return _probe.place(GUEST).distance_to(_lot(GUESTS_SPOT)) > BACKWARDS_M)
	var way_m: float = _probe.place(GUEST).distance_to(_lot(POST))
	_equal([way_m > BACKWARDS_M + 5.0, _farthest_from(_lot(POST)) < ALIKE_M], [true, true],
			"a guest who walks away backwards holds it with their eyes (%.1f m off, it moved %.2f)" % [
			way_m, _farthest_from(_lot(POST))])
	_press(GUEST, KEY_SHIFT, true)
	await _is(CHASE, "until they turn around to run")
	_press(GUEST, KEY_SHIFT, false)
	_press(GUEST, KEY_S, false)


## Put there as a swap does, with a guest by its post for it to stalk and nobody looking.
func _it_gets_off_a_roof() -> void:
	var route: Route = current_scene.get_node(^"Route") as Route
	await _put_facing(HOST, _lot(HOSTS_SPOT), _lot(HOSTS_SPOT + Vector3.LEFT))
	await _put_facing(GUEST, _lot(GUESTS_SPOT), _lot(GUESTS_SPOT + FARTHER))
	_enemy.post = _lot(POST)
	_enemy.put(NightCheck.roof_spot(route))
	await _until(func() -> bool: return not NightCheck.is_up(route, _enemy))
	_equal(NightCheck.is_up(route, _enemy), false, "left on a roof by a swap, it gets down from it")


## With this place for its own, or it would go home.
func _stands_at_post() -> void:
	_enemy.post = _lot(POST)
	_enemy.put(_lot(POST))
