extends SceneTree
## Teste headless dos VFX: dispara cada efeito, confere orcamento,
## CameraJuice e integracao por sinais (stubs dos sinais reais).
## Rodar: godot --headless --path . --script res://scenes/vfx/vfx_headless_check.gd
var _passed: int = 0
var _failed: int = 0
class WizardStub:
	extends Node3D
	signal tumble_started(duration: float, impact_dir: Vector3)
	signal tumble_ended
	var velocity: Vector3 = Vector3.ZERO
	var on_floor: bool = true
	func is_grounded() -> bool: return on_floor
class ArenaStub:
	extends Node3D
	signal ring_passed(ring_index: int, body: Node3D)
	signal body_returned(body: Node3D, return_point: Vector3)
class BroomStub:
	extends Node3D
	signal anchor_engaged
	signal anchor_released
class HandsStub:
	extends Node3D
	signal item_released(body: Node3D)
func _initialize() -> void:
	call_deferred(&"_run")
func _run() -> void:
	var tuning: VfxTuningData = load("res://data/vfx/vfx_tuning.tres") as VfxTuningData
	_check(tuning != null, "vfx_tuning.tres carrega como VfxTuningData")
	_check(tuning.scaled_amount(999) == tuning.max_particles_per_effect, "scaled_amount respeita o teto por emissor")
	var total_budget: int = 0
	total_budget += await _test_dust()
	total_budget += await _test_stars()
	total_budget += await _test_turbo()
	total_budget += await _test_ring()
	total_budget += await _test_crate()
	total_budget += await _test_splash()
	_check(total_budget <= 220, "orcamento total dos 6 efeitos <= 220 (%d)" % total_budget)
	VfxCameraCheck.new().run(root, _check)
	await _test_director()
	print("VFX SUMMARY: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
func _spawn(path: String) -> VfxEffect:
	var scene: PackedScene = load(path) as PackedScene
	_check(scene != null, "cena carrega: " + path)
	var effect: VfxEffect = scene.instantiate() as VfxEffect
	root.add_child(effect)
	return effect
func _check_budget(effect: VfxEffect, label: String) -> int:
	var budget: int = effect.particle_budget()
	_check(budget <= 64, "%s orcamento modesto (%d)" % [label, budget])
	for child: Node in effect.get_children():
		var emitter: GPUParticles3D = child as GPUParticles3D
		if emitter != null:
			_check(emitter.amount <= 48, "%s/%s amount <= 48 (%d)" % [label, emitter.name,
					emitter.amount])
	return budget
func _test_dust() -> int:
	var dust: DustPuff = _spawn("res://scenes/vfx/dust_puff.tscn") as DustPuff
	await process_frame
	dust.play(1.4)
	_check(dust.is_playing(), "DustPuff.play emite (pouso)")
	dust.set_running(true, 0.8)
	_check(dust.is_running(), "DustPuff.set_running liga rastro de corrida")
	dust.set_running(false)
	_check(not dust.is_running(), "DustPuff.set_running(false) desliga")
	var budget: int = _check_budget(dust, "DustPuff")
	dust.queue_free()
	await process_frame
	return budget
func _test_stars() -> int:
	var stars: TumbleStars = _spawn("res://scenes/vfx/tumble_stars.tscn") as TumbleStars
	await process_frame
	var finished_count: Array[int] = [0]
	stars.finished.connect(func(_e: VfxEffect) -> void: finished_count[0] += 1)
	stars.play(0.25)
	_check(stars.is_playing() and stars.star_count() == 5, "TumbleStars.play gira 5 estrelas")
	var star: MeshInstance3D = stars.get_node("Star0") as MeshInstance3D
	var flat: float = Vector2(star.position.x, star.position.z).length()
	_check(absf(flat - 0.42) < 0.01 and star.visible, "estrela na orbita do tuning (r=%.2f)" % flat)
	await create_timer(0.45).timeout
	_check(not stars.is_playing() and finished_count[0] == 1, "TumbleStars termina e emite finished")
	stars.queue_free()
	await process_frame
	return stars.particle_budget() if is_instance_valid(stars) else 0
func _test_turbo() -> int:
	var turbo: TurboTrail = _spawn("res://scenes/vfx/turbo_trail.tscn") as TurboTrail
	await process_frame
	turbo.set_turbo(true, 0.9)
	_check(turbo.is_playing() and absf(turbo.turbo_ratio() - 0.9) < 0.001, "TurboTrail.set_turbo liga o rastro (ratio=velocidade)")
	# Speedlines proporcionais a velocidade, canal proprio:
	var lines: GPUParticles3D = turbo.get_node("Speedlines") as GPUParticles3D
	turbo.set_speed_ratio(0.2)
	_check(not turbo.speedlines_emitting() and absf(lines.amount_ratio - 0.2) < 0.001, "speedlines lentas: amount proporcional, sem emitir")
	turbo.set_speed_ratio(0.9)
	_check(turbo.speedlines_emitting() and absf(lines.amount_ratio - 0.9) < 0.001, "speedlines rapidas: amount 0.9 emitindo")
	turbo.set_turbo(false)
	_check(turbo.turbo_ratio() == 0.0 and turbo.speedlines_emitting(), "soltar turbo mantem speedlines da velocidade")
	turbo.stop()
	_check(not turbo.is_playing(), "TurboTrail.stop desliga os dois canais")
	var budget: int = _check_budget(turbo, "TurboTrail")
	turbo.queue_free()
	await process_frame
	return budget
func _test_ring() -> int:
	var ring: RingGlow = _spawn("res://scenes/vfx/ring_glow.tscn") as RingGlow
	await process_frame
	ring.set_idle_glow(true)
	_check(ring.is_idle_glowing(), "RingGlow idle glow liga")
	ring.play(1.0)
	_check(ring.is_playing(), "RingGlow.play pulsa e solta fagulhas")
	var budget: int = _check_budget(ring, "RingGlow")
	ring.queue_free()
	await process_frame
	return budget
func _test_crate() -> int:
	var crate: CrateImpact = _spawn("res://scenes/vfx/crate_impact.tscn") as CrateImpact
	await process_frame
	crate.burst_along(Vector3(0.4, 1.0, 0.0), 1.5)
	_check(crate.is_playing(), "CrateImpact.burst_along emite lascas+poeira")
	var budget: int = _check_budget(crate, "CrateImpact")
	crate.queue_free()
	await process_frame
	return budget
func _test_splash() -> int:
	var splash: AbyssReturnSplash = _spawn("res://scenes/vfx/abyss_return_splash.tscn") as AbyssReturnSplash
	await process_frame
	splash.play(1.0)
	_check(splash.is_playing(), "AbyssReturnSplash.play emite coluna+anel")
	var ring: MeshInstance3D = splash.get_node("GroundRing") as MeshInstance3D
	_check(ring.visible, "anel do splash visivel no retorno")
	var budget: int = _check_budget(splash, "AbyssReturnSplash")
	splash.queue_free()
	await process_frame
	return budget
func _test_director() -> void:
	var director: VfxDirector = (load("res://scenes/vfx/vfx_director.tscn")
			as PackedScene).instantiate() as VfxDirector
	root.add_child(director)
	var wizard: WizardStub = WizardStub.new()
	root.add_child(wizard)
	var arena: ArenaStub = ArenaStub.new()
	root.add_child(arena)
	var broom: BroomStub = BroomStub.new()
	root.add_child(broom)
	var hands: HandsStub = HandsStub.new()
	root.add_child(hands)
	var camera: Camera3D = Camera3D.new()
	root.add_child(camera)
	director.bind_wizard(wizard)
	var wizard_p2: WizardStub = WizardStub.new()
	root.add_child(wizard_p2)
	director.bind_wizard(wizard_p2)
	director.bind_wizard(wizard_p2)  # idempotente
	_check(director.bound_wizard_count() == 2, "VFX com paridade P2 (2 magos)")
	director.bind_arena(arena)
	director.bind_broom(broom)
	director.bind_hands(hands)
	director.bind_camera(camera)
	await process_frame
	var before: int = director.get_child_count()
	wizard.tumble_started.emit(1.6, Vector3.RIGHT)
	_check(director.get_child_count() > before, "tumble_started spawna poeira via diretor")
	_check(director.camera_juice().get_trauma() > 0.0, "tumble_started gera shake")
	var stars: TumbleStars = wizard.get_node("TumbleStars") as TumbleStars
	_check(stars != null and stars.is_playing(), "tumble_started liga as estrelas no mago")
	wizard.tumble_ended.emit()
	_check(not stars.is_playing(), "tumble_ended para as estrelas")
	wizard_p2.tumble_started.emit(1.6, Vector3.LEFT)
	var stars_p2: TumbleStars = wizard_p2.get_node("TumbleStars") as TumbleStars
	_check(stars_p2 != null and stars_p2.is_playing(), "tombo do P2 liga as estrelas dele")
	_check(director.is_hitstopping() and Engine.time_scale < 1.0, "hitstop curto no tombo (time_scale %.2f)" % Engine.time_scale)
	await create_timer(0.2, true, false, true).timeout
	_check(Engine.time_scale == 1.0 and not director.is_hitstopping(), "hitstop restaura o time_scale")
	wizard_p2.tumble_ended.emit()
	arena.ring_passed.emit(0, wizard)
	arena.body_returned.emit(wizard, Vector3(2.0, 0.0, 2.0))
	broom.anchor_engaged.emit()
	var crate_body: RigidBody3D = RigidBody3D.new()
	root.add_child(crate_body)
	hands.item_released.emit(crate_body)
	_check(director.get_child_count() >= before + 5, "anel/abismo/ancora/caixa spawnam efeitos (%d filhos)"
			% director.get_child_count())
	director.set_turbo(true, 1.0)
	var trail: TurboTrail = broom.get_node("TurboTrail") as TurboTrail
	_check(trail != null and trail.is_playing(), "set_turbo liga o rastro na vassoura")
	director.set_turbo(false)
	# Pouso por polling: cai rapido e toca o chao.
	wizard.on_floor = false
	wizard.velocity = Vector3(0.0, -8.0, 0.0)
	director._physics_process(0.016)
	var pre_land: int = director.get_child_count()
	wizard.on_floor = true
	wizard.velocity = Vector3.ZERO
	director._physics_process(0.016)
	_check(director.get_child_count() > pre_land, "pouso detectado por polling spawna poeira")
	# auto_free: one-shot se libera ao terminar.
	var dust: DustPuff = director.play_dust_at(Vector3.ZERO, 1.0)
	_check(dust.auto_free, "one-shot do diretor tem auto_free")
	await create_timer(0.9).timeout
	_check(not is_instance_valid(dust), "one-shot liberado apos finished")
	for node: Node in [director, wizard, wizard_p2, arena, broom, hands, camera, crate_body]:
		node.queue_free()
	await process_frame
func _check(condition: bool, label: String) -> void:
	if condition:
		_passed += 1
		print("PASS: " + label)
	else:
		_failed += 1
		push_error("FAIL: " + label)
