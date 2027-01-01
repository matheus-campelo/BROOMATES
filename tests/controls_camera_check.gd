extends SceneTree # seconds: 6 # green: ^CONTROLS SUMMARY: [1-9][0-9]* passed, 0 failed
## Teste focado Onda 1 controles/camera: analogico proporcional, coyote,
## jump buffer, costura PlayerInput (injecao = rede/teste), suavizacao e
## modos/shake da camera, e integracao no mago (meio stick anda devagar,
## topo+sprint corre, pulo bufferizado sai do chao).
## Rodar: godot --headless --path . --script res://tests/controls_camera_check.gd

var _passed: int = 0
var _failed: int = 0


func _initialize() -> void:
	call_deferred(&"_run")


func _run() -> void:
	_test_shape_analog()
	_test_coyote_and_buffer()
	_test_injection_seam()
	await _test_camera()
	await _test_wizard_integration()
	print("CONTROLS SUMMARY: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _test_shape_analog() -> void:
	var dz: float = 0.18
	var ex: float = 1.35
	_assert(PlayerInput.shape_analog(Vector2(0.1, 0.0), dz, ex) == Vector2.ZERO,
		"analog: dentro da deadzone = zero")
	var full: Vector2 = PlayerInput.shape_analog(Vector2(0.0, -1.0), dz, ex)
	_assert(absf(full.length() - 1.0) < 0.001, "analog: topo do stick = magnitude 1")
	var half: Vector2 = PlayerInput.shape_analog(Vector2(0.0, -0.6), dz, ex)
	_assert(half.length() > 0.15 and half.length() < 0.65,
		"analog: meio stick proporcional (%.3f), nao botao" % half.length())
	var quarter: Vector2 = PlayerInput.shape_analog(Vector2(0.0, -0.35), dz, ex)
	_assert(quarter.length() > 0.0 and quarter.length() < half.length(),
		"analog: curva monotona (quarto < meio)")
	var diag: Vector2 = PlayerInput.shape_analog(Vector2(0.7, -0.7), dz, ex)
	_assert(absf(diag.x + diag.y) < 0.001 and diag.length() <= 1.001,
		"analog: diagonal preserva direcao e nao passa de 1")
	var just_out: Vector2 = PlayerInput.shape_analog(Vector2(0.0, -0.2), dz, ex)
	_assert(just_out.length() > 0.0 and just_out.length() < 0.05,
		"analog: sair da deadzone nao da salto (reescala)")


func _frame(input: PlayerInput, grounded: bool, jump_edge: bool) -> void:
	input.inject_snapshot(Vector2.ZERO, Vector2.ZERO, false, false, jump_edge, jump_edge)
	input.poll(1.0 / 60.0)
	input.note_grounded(grounded, 1.0 / 60.0)


func _test_coyote_and_buffer() -> void:
	var input: PlayerInput = PlayerInput.new()
	root.add_child(input)
	# Coyote: sai do chao, aperta 4 frames depois (~0,07 s < 0,12 s) -> pula.
	_frame(input, true, false)
	for i: int in 4:
		_frame(input, false, false)
	_frame(input, false, true)
	_assert(input.try_consume_jump(), "coyote: pulo logo apos a borda vale")
	_assert(not input.try_consume_jump(), "coyote: nao pula duas vezes")
	# Coyote expirado: 12 frames no ar (~0,2 s) -> nao pula.
	_frame(input, true, false)
	for i: int in 12:
		_frame(input, false, false)
	_frame(input, false, true)
	_assert(not input.try_consume_jump(), "coyote: janela expirada nao pula")
	# Buffer: aperta no ar, pousa 4 frames depois -> pula no pouso.
	for i: int in 20:
		_frame(input, false, false)
	_frame(input, false, true)
	_assert(input.is_jump_buffered(), "buffer: aperto no ar fica guardado")
	for i: int in 4:
		_frame(input, false, false)
	_frame(input, true, false)
	_assert(input.try_consume_jump(), "buffer: pulo sai ao pousar")
	# Buffer expirado: aperta cedo demais, pousa 20 frames depois.
	for i: int in 20:
		_frame(input, false, false)
	_frame(input, false, true)
	for i: int in 20:
		_frame(input, false, false)
	_frame(input, true, false)
	_assert(not input.try_consume_jump(), "buffer: aperto velho nao pula no pouso")
	input.queue_free()


func _test_injection_seam() -> void:
	var input: PlayerInput = PlayerInput.new()
	root.add_child(input)
	input.set_local_enabled(false)
	input.poll(1.0 / 60.0)
	_assert(input.move_vector == Vector2.ZERO and not input.sprint_held,
		"costura: avatar sem input local le snapshot zerado")
	input.inject_snapshot(Vector2(0.0, -1.0), Vector2.ZERO, true, false, false, false)
	input.poll(1.0 / 60.0)
	_assert(input.move_vector.length() > 0.99 and input.sprint_held,
		"costura: snapshot injetado (rede/teste) substitui a leitura local")
	input.poll(1.0 / 60.0)
	_assert(input.move_vector == Vector2.ZERO,
		"costura: injecao e consumida uma vez, nao gruda")
	input.queue_free()


func _test_camera() -> void:
	var rig: ThirdPersonCamera = ThirdPersonCamera.new()
	rig.capture_mouse_on_ready = false
	var arm: SpringArm3D = SpringArm3D.new()
	arm.name = "SpringArm3D"
	var cam: Camera3D = Camera3D.new()
	cam.name = "Camera3D"
	arm.add_child(cam)
	rig.add_child(arm)
	root.add_child(rig)
	await process_frame
	# Suavizacao: queue move o alvo, a camera persegue sem teleportar.
	rig.queue_look_delta(0.6, 0.0)
	_assert(absf(rig.get_yaw()) < 0.01 and absf(rig.get_target_yaw() - 0.6) < 0.001,
		"camera: olhar humano move o alvo, nao a camera de uma vez")
	rig._process(1.0 / 60.0)
	var midway: float = rig.get_yaw()
	_assert(midway > 0.05 and midway < 0.6,
		"camera: perseguicao exponencial passa pelo meio (%.3f)" % midway)
	for i: int in 60:
		rig._process(1.0 / 60.0)
	_assert(absf(rig.get_yaw() - 0.6) < 0.01, "camera: converge para o alvo")
	rig.queue_look_delta(0.0, 10.0)
	_assert(rig.get_target_yaw() > 0.0 and absf(rig.get_pitch()) <= deg_to_rad(55.0) + 0.001,
		"camera: alvo de pitch clampado em 55 graus")
	rig.apply_look_delta(-0.6, -10.0)
	_assert(absf(rig.get_yaw()) < 0.001 and rig.get_pitch() >= deg_to_rad(-65.0) - 0.001,
		"camera: apply_look_delta continua snap imediato com clamp")
	# Modos distintos.
	rig.set_mode(ThirdPersonCamera.Mode.EXPLORE)
	var explore: Vector3 = rig.framing_targets()
	rig.set_mode(ThirdPersonCamera.Mode.SPRINT)
	var sprint: Vector3 = rig.framing_targets()
	rig.set_mode(ThirdPersonCamera.Mode.FLIGHT)
	rig.set_flight_speed_factor(0.0)
	var flight_slow: Vector3 = rig.framing_targets()
	rig.set_flight_speed_factor(1.0)
	var flight_fast: Vector3 = rig.framing_targets()
	rig.set_mode(ThirdPersonCamera.Mode.TUMBLE)
	var tumble: Vector3 = rig.framing_targets()
	rig.set_inspect_zoom(true)
	var inspect: Vector3 = rig.framing_targets()
	rig.set_inspect_zoom(false)
	_assert(sprint.y > explore.y and sprint.x > explore.x,
		"camera: sprint abre FOV e afasta")
	_assert(flight_slow.x > sprint.x and flight_fast.y > flight_slow.y,
		"camera: voo afasta mais e FOV escala com a velocidade")
	_assert(tumble.y < explore.y and tumble.x > explore.x,
		"camera: tombo afasta e fecha o FOV")
	_assert(inspect.x < explore.x and inspect.y < explore.y,
		"camera: inspect aproxima e estreita (prioridade)")
	# Transicao de FOV suave ate o alvo do modo.
	rig.set_mode(ThirdPersonCamera.Mode.SPRINT)
	var fov_before: float = cam.fov
	rig._process(1.0 / 60.0)
	_assert(cam.fov > fov_before and cam.fov < sprint.y,
		"camera: FOV transiciona com curva, sem salto")
	# Shake por trauma: acumula, desloca e decai de volta a zero.
	rig.add_shake(0.55)
	_assert(rig.get_shake_trauma() > 0.5, "shake: trauma acumula")
	var max_offset: float = 0.0
	for i: int in 10:
		rig._process(1.0 / 60.0)
		max_offset = maxf(max_offset, absf(cam.h_offset) + absf(cam.v_offset))
	_assert(max_offset > 0.005, "shake: camera desloca de verdade")
	for i: int in 90:
		rig._process(1.0 / 60.0)
	_assert(rig.get_shake_trauma() == 0.0 and absf(cam.h_offset) < 0.001,
		"shake: trauma decai e o offset volta a zero")
	rig.queue_free()


func _test_wizard_integration() -> void:
	var floor_body: StaticBody3D = StaticBody3D.new()
	floor_body.collision_layer = 1
	floor_body.collision_mask = 0
	var floor_shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(40.0, 1.0, 40.0)
	floor_shape.shape = box
	floor_shape.position.y = -0.5
	floor_body.add_child(floor_shape)
	root.add_child(floor_body)
	var scene: PackedScene = load("res://scenes/player/wizard_player.tscn") as PackedScene
	var wizard: WizardPlayer = scene.instantiate() as WizardPlayer
	wizard.position = Vector3(0.0, 0.1, 0.0)
	root.add_child(wizard)
	var input: PlayerInput = wizard.get_node("PlayerInput") as PlayerInput
	_assert(input != null, "mago: PlayerInput existe na cena")
	for i: int in 20:
		await physics_frame
	_assert(wizard.is_on_floor(), "mago: pousa no chao do teste")
	# Meio stick: velocidade proporcional, bem abaixo do walk cheio.
	for i: int in 45:
		input.inject_snapshot(Vector2(0.0, -0.6), Vector2.ZERO, false, false, false, false)
		await physics_frame
	var half_speed: float = Vector2(wizard.velocity.x, wizard.velocity.z).length()
	_assert(half_speed > 0.8 and half_speed < wizard.walk_speed * 0.75,
		"mago: meio stick anda proporcional (%.2f de %.2f)" % [half_speed, wizard.walk_speed])
	# Topo + sprint: passa do walk e a camera entra em modo SPRINT.
	for i: int in 45:
		input.inject_snapshot(Vector2(0.0, -1.0), Vector2.ZERO, true, false, false, false)
		await physics_frame
	var sprint_speed: float = Vector2(wizard.velocity.x, wizard.velocity.z).length()
	_assert(sprint_speed > wizard.walk_speed + 1.0,
		"mago: topo+sprint corre (%.2f)" % sprint_speed)
	var rig: ThirdPersonCamera = wizard.get_node("CameraRig") as ThirdPersonCamera
	_assert(rig.get_mode() == ThirdPersonCamera.Mode.SPRINT,
		"mago: sprint liga o modo SPRINT da camera")
	# Para, espera assentar e pula com a borda injetada.
	for i: int in 30:
		input.inject_snapshot(Vector2.ZERO, Vector2.ZERO, false, false, false, false)
		await physics_frame
	_assert(rig.get_mode() == ThirdPersonCamera.Mode.EXPLORE,
		"mago: parar volta a camera para EXPLORE")
	input.inject_snapshot(Vector2.ZERO, Vector2.ZERO, false, false, true, true)
	await physics_frame
	await physics_frame
	_assert(wizard.velocity.y > 2.0 or not wizard.is_on_floor(),
		"mago: pulo injetado sai do chao (vy=%.2f)" % wizard.velocity.y)
	# Tombo liga modo TUMBLE + shake.
	wizard.trigger_tumble(Vector3(2.0, 0.0, 0.0), 1.6, false)
	_assert(rig.get_mode() == ThirdPersonCamera.Mode.TUMBLE and rig.get_shake_trauma() > 0.3,
		"mago: tombo liga modo TUMBLE e shake na camera")
	wizard.queue_free()
	floor_body.queue_free()


func _assert(condition: bool, label: String) -> void:
	if condition:
		_passed += 1
		print("PASS: %s" % label)
	else:
		_failed += 1
		push_error("FAIL: %s" % label)
