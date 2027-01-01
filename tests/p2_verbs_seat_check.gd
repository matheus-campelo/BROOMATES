extends SceneTree # seconds: 12 # green: ^P2_VERBS_SEAT: PASS
## Prova focada Onda 3 (arquitetura + verbos P2): P2 e o mesmo
## WizardPlayer com perfil p2_* (sem driver na arena, fisica propria),
## agacha ([.]) e agarra/solta ([,]) pelo arbitro unico sem ler o E/F
## do P1; Enter segurando nao embarca (hands_full); snapshot completo
## serializavel; assentos como dado 2-4. Teclas fisicas entram por
## Input.parse_input_event (acoes do InputMap, sem tecla hardcoded).
## Rodar: godot --headless --path . --script res://tests/p2_verbs_seat_check.gd

const WORLD: PackedScene = preload("res://scenes/main/game_world.tscn")
const OPEN: Vector3 = Vector3(-8.0, 0.05, 7.0)

var _failures: int = 0
var _p1: WizardPlayer = null
var _p2: WizardPlayer = null
var _broom: Broom = null
var _box: RigidBody3D = null


func _initialize() -> void:
	call_deferred(&"_run")


func _check(cond: bool, name: String, detail: String = "") -> void:
	print("P2VERBS %s: %s %s" % [name, "PASS" if cond else "FAIL", detail])
	if not cond:
		_failures += 1


func _frames(count: int) -> void:
	for i: int in count:
		await physics_frame


func _key(code: Key, pressed: bool) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)


func _tap_key(code: Key) -> void:
	_key(code, true)
	await _frames(3)
	_key(code, false)
	await _frames(3)


func _tap_action(action: StringName) -> void:
	Input.action_press(action)
	await _frames(3)
	Input.action_release(action)
	await _frames(3)


func _teleport(wizard: WizardPlayer, pos: Vector3, yaw: float) -> void:
	wizard.global_position = pos
	wizard.velocity = Vector3.ZERO
	(wizard.get_node("VisualRoot") as Node3D).rotation.y = yaw


func _anim(wizard: WizardPlayer) -> StringName:
	var visual: WizardVisual = wizard.get_node("VisualRoot") as WizardVisual
	return visual.get_animator().current_animation_name()


func _run() -> void:
	var world: Node3D = WORLD.instantiate() as Node3D
	root.add_child(world)
	await _frames(90)
	_p1 = world.get_node("WizardPlayer") as WizardPlayer
	_p2 = world.get_node("WizardPlayerP2") as WizardPlayer
	_broom = world.get_node("Broom") as Broom
	_box = world.get_node("TestLightBox") as RigidBody3D
	_check(_broom.is_anchored(), "vassoura ancorada p/ staging")
	_check(_p2.local_player_index == 1 and _p2.is_physics_processing()
		and not _p2.owns_presentation,
		"P2 mesmo WizardPlayer: perfil 1, fisica propria, sem camera/HUD")
	_check(world.get_node_or_null(^"GreyboxArena/P2LocalDriver") == null,
		"sem driver do P2 na arena")
	_test_snapshot_and_seats()
	_teleport(_p1, Vector3(8.0, 0.05, -8.0), 0.0)  # P1 longe: E e so do P2
	await _test_crouch()
	await _test_grab_drop()
	await _test_hands_full_and_board()
	_test_stamina()
	_key(KEY_PERIOD, false)
	_key(KEY_COMMA, false)
	_key(KEY_UP, false)
	print("P2_VERBS_SEAT: %s (%d falhas)" % ["PASS" if _failures == 0 else "FAIL", _failures])
	quit(0 if _failures == 0 else 1)


func _test_crouch() -> void:
	_teleport(_p2, OPEN, 0.0)
	await _frames(10)
	_key(KEY_PERIOD, true)
	await _frames(30)
	var capsule: CapsuleShape3D = (_p2.get_node("CollisionShape3D") \
		as CollisionShape3D).shape as CapsuleShape3D
	_check(_p2.is_crouching() and capsule.height < 1.3,
		"P2 [.] agacha: capsula encolhe", "h=%.2fm" % capsule.height)
	_check(_anim(_p2) == &"crouch_idle", "P2 agachado anima crouch_idle",
		"anim=%s" % _anim(_p2))
	_key(KEY_UP, true)
	await _frames(50)
	var speed: float = Vector2(_p2.velocity.x, _p2.velocity.z).length()
	_check(speed > 2.2 and speed < 3.4, "P2 agachado anda na velocidade de agachar",
		"v=%.2fm/s" % speed)
	_check(_anim(_p2) == &"crouch_walk", "P2 agachado andando anima crouch_walk",
		"anim=%s" % _anim(_p2))
	_key(KEY_UP, false)
	_key(KEY_PERIOD, false)
	await _frames(30)
	_check(not _p2.is_crouching() and capsule.height > 1.45,
		"P2 solta [.] e levanta", "h=%.2fm" % capsule.height)


func _test_grab_drop() -> void:
	_teleport(_p2, OPEN, 0.0)
	_box.global_position = OPEN + Vector3(0.0, 0.5, -1.2)
	_box.linear_velocity = Vector3.ZERO
	_box.angular_velocity = Vector3.ZERO
	_box.sleeping = false
	await _frames(15)
	var hands: PlayerHands = _p2.get_node("HandsController") as PlayerHands
	await _tap_key(KEY_COMMA)
	_check(hands.is_holding() and hands.get_held_body() == _box,
		"P2 [,] agarra a caixa leve")
	await _frames(40)
	_check(_anim(_p2) == &"carry_light_idle",
		"P2 segurando anima carry_light_idle", "anim=%s" % _anim(_p2))
	_key(KEY_UP, true)
	await _frames(50)
	_key(KEY_UP, false)
	var dist: float = _box.global_position.distance_to(hands.get_hold_target_position())
	_check(hands.is_holding() and dist <= 0.15,
		"P2 carrega andando, item nas maos", "dist=%.3fm" % dist)
	await _frames(20)
	await _tap_key(KEY_COMMA)
	_check(not hands.is_holding(), "P2 [,] solta a caixa")
	await _frames(10)


func _test_hands_full_and_board() -> void:
	var hands: PlayerHands = _p2.get_node("HandsController") as PlayerHands
	var seat: SeatController = _p2.get_node("SeatController") as SeatController
	# Segurando perto da vassoura: E nao embarca nem solta (soltar e [,]).
	_teleport(_p2, _broom.global_position + Vector3(-1.7, -0.6, 0.0), -PI / 2.0)
	_box.global_position = _p2.global_position + Vector3(0.85, 0.45, 0.0)
	_box.linear_velocity = Vector3.ZERO
	_box.sleeping = false
	await _frames(15)
	await _tap_key(KEY_COMMA)
	_check(hands.is_holding(), "staging: P2 segurando ao lado da vassoura")
	await _tap_action(&"grab_interact")
	_check(not seat.is_seated() and hands.is_holding(),
		"E do P1 nao embarca nem solta o P2 (tecla propria)")
	await _tap_action(&"p2_interact")
	_check(not seat.is_seated() and hands.is_holding(),
		"Enter segurando: nao embarca (hands_full) nem solta")
	await _tap_key(KEY_COMMA)
	_check(not hands.is_holding(), "P2 [,] solta antes de embarcar")
	_box.global_position = Vector3(6.0, 0.5, -6.0)
	await _frames(10)
	await _tap_action(&"p2_interact")
	_check(seat.is_seated() and seat.get_seat_index() == 1,
		"Enter embarca no assento amarrado do P2 (Seat2)")
	await _tap_action(&"p2_interact")
	_check(not seat.is_seated(), "Enter desembarca com vassoura ancorada")


func _test_snapshot_and_seats() -> void:
	var input: PlayerInput = PlayerInput.new()  # a wizard's gate drops what its state does not use
	input.inject_snapshot_data({
		&"move": Vector2(0.0, -1.0), &"interact_edge": true,
		&"grab_edge": true, &"throw_held": true, &"seat_alt": 0.75,
		&"seat_brake": true, &"bell_edge": true,
	})
	input.poll(1.0 / 60.0)
	var snap: Dictionary = input.make_snapshot()
	input.free()
	_check(snap.size() >= 24 and bool(snap[&"interact_edge"])
		and bool(snap[&"grab_edge"]) and bool(snap[&"throw_held"])
		and absf(float(snap[&"seat_alt"]) - 0.75) < 0.001
		and bool(snap[&"seat_brake"]) and bool(snap[&"bell_edge"]),
		"snapshot completo verbos+assento serializavel", "campos=%d" % snap.size())
	_check(_broom.get_seat_count() == 2
		and _broom.get_seat_definition(0).verb == &"turbo"
		and _broom.get_seat_definition(1).axis == &"altitude",
		"assentos grupo 2 como dado (papel/eixo/verbo)")
	_check(_broom.set_group_size(4) and _broom.get_seat_count() == 4
		and _broom.get_seat_marker(3) != null
		and _broom.get_seat_definition(3).role == &"tactical",
		"assentos grupo 4 como dado, Seat4 nasce do offset")
	_check(_broom.set_group_size(3) and _broom.get_seat_count() == 3
		and _broom.set_group_size(2) and _broom.get_seat_count() == 2,
		"layout volta p/ grupo 3/2 com vassoura vazia")


func _test_stamina() -> void:
	var stamina: WizardStamina = WizardStamina.new()
	stamina.setup(100.0, 24.0, 18.0, 0.8, 15.0)
	var sprinting: bool = false
	for i: int in 260:  # drena 100 em ~4,2 s (250 ticks) e exaure
		sprinting = stamina.update(1.0 / 60.0, true)
	_check(not sprinting and stamina.is_exhausted() and stamina.current() <= 0.01,
		"stamina exaure segurando sprint", "atual=%.1f" % stamina.current())
	for i: int in 60:  # 1 s solto: delay 0,8 + 0,2 s de regen < limiar 15
		stamina.update(1.0 / 60.0, false)
	_check(stamina.is_exhausted() and not stamina.update(1.0 / 60.0, true),
		"stamina exausta nao volta antes do limiar", "atual=%.1f" % stamina.current())
	for i: int in 120:
		stamina.update(1.0 / 60.0, false)
	_check(not stamina.is_exhausted() and stamina.update(1.0 / 60.0, true),
		"stamina recupera apos o limiar e sprinta", "atual=%.1f" % stamina.current())
