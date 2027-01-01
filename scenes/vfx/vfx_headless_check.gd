extends SceneTree # seconds: 7 # green: ^VFX SUMMARY: [1-9][0-9]* passed, 0 failed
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
	signal body_placed(body: Node3D, point: Vector3, reason: BodySnapshot.Move)
class BroomStub:
	extends Node3D
	signal anchor_engaged
	signal anchor_released
	signal impact_wobble(speed: float)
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
	total_budget += await _test_fragile()
	total_budget += await _test_splash()
	total_budget += await _test_altar()
	_check(total_budget <= 220, "orcamento total dos 7 efeitos <= 220 (%d)" % total_budget)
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
	var dust: DustPuff = _spawn("res://scenes/vfx/vfx_dust_puff.tscn") as DustPuff
	await process_frame
	dust.play(1.4)
	_check(dust.is_playing(), "DustPuff.play emite (pouso)")
	dust.set_running(true, Vector3(8.2, 0.0, 0.0))
	_check(dust.is_running(), "DustPuff.set_running liga rastro de corrida")
	dust.set_running(false)
	_check(not dust.is_running(), "DustPuff.set_running(false) desliga")
	var budget: int = _check_budget(dust, "DustPuff")
	dust.queue_free()
	await process_frame
	return budget
func _test_stars() -> int:
	var stars: TumbleStars = _spawn("res://scenes/vfx/vfx_tumble_stars.tscn") as TumbleStars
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
	var turbo: BroomTurbo = _spawn("res://scenes/vfx/vfx_broom_turbo.tscn") as BroomTurbo
	await process_frame
	turbo.set_turbo(true, 0.9)
	_check(turbo.is_playing() and absf(turbo.turbo_ratio() - 0.9) < 0.001, "BroomTurbo.set_turbo liga o rastro (ratio=velocidade)")
	# Speedlines proporcionais a velocidade, canal proprio:
	var lines: GPUParticles3D = turbo.get_node("Speedlines") as GPUParticles3D
	turbo.set_speed_ratio(0.2)
	_check(not turbo.speedlines_emitting() and absf(lines.amount_ratio - 0.2) < 0.001, "speedlines lentas: amount proporcional, sem emitir")
	turbo.set_speed_ratio(0.9)
	_check(turbo.speedlines_emitting() and absf(lines.amount_ratio - 0.9) < 0.001, "speedlines rapidas: amount 0.9 emitindo")
	turbo.set_turbo(false)
	_check(turbo.turbo_ratio() == 0.0 and turbo.speedlines_emitting(), "soltar turbo mantem speedlines da velocidade")
	turbo.stop()
	_check(not turbo.is_playing(), "BroomTurbo.stop desliga os dois canais")
	var budget: int = _check_budget(turbo, "BroomTurbo")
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
func _test_fragile() -> int:
	var fragile: FragileImpact = _spawn("res://scenes/vfx/vfx_fragile_impact.tscn") as FragileImpact
	await process_frame
	fragile.burst_along(Vector3(0.4, 1.0, 0.0), 1.5)
	_check(fragile.is_playing(), "FragileImpact.burst_along emite faiscas+lascas+poeira")
	var budget: int = _check_budget(fragile, "FragileImpact")
	fragile.queue_free()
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
## Intent: docs/ART_DIRECTION.md 4, "energia subindo durante os 3s de transcrição".
func _test_altar() -> int:
	var altar: AltarChannel = _spawn("res://scenes/vfx/vfx_altar_channel.tscn") as AltarChannel
	await process_frame
	var ring: Node3D = altar.get_node("Wave0") as Node3D
	altar.set_progress(0.5)
	altar._process(0.1)
	var low: float = ring.position.y
	altar._process(0.5)
	_check(altar.is_playing() and ring.visible and ring.position.y > low + 0.2, "energy climbs the altar during a copy (%.2f to %.2f m)" % [low, ring.position.y])
	altar.set_progress(0.0)
	_check(not altar.is_playing() and not ring.visible, "and nothing is left of it after")
	var budget: int = _check_budget(altar, "AltarChannel")
	altar.queue_free()
	await process_frame
	return budget
## Intent: docs/PROGRESS.md M2.7d, "trauma proporcional ao impacto": 10 m/s is the whole of
## it, and from 8 m away it falls to nothing at 20 m.
func _test_hits(director: VfxDirector, broom: BroomStub, camera: Camera3D) -> void:
	var felt: Array[float] = []
	for hit: Array in [[4.0, 5.0], [8.0, 5.0], [8.0, 14.0], [8.0, 30.0]]:
		director.camera_juice().bind(camera)  # forgets the last one
		camera.global_position = broom.global_position + Vector3.BACK * float(hit[1])
		broom.impact_wobble.emit(float(hit[0]))
		felt.append(snappedf(director.camera_juice().get_trauma(), 0.01))
	_check(felt == [0.4, 0.8, 0.4, 0.0], "a hit of the broom shakes by its speed and how near it is (%s)" % [felt])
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
	director.bind_camera(camera)
	await process_frame
	var before: int = director.get_child_count()
	wizard.tumble_started.emit(1.6, Vector3.RIGHT)
	_check(director.get_child_count() > before, "tumble_started spawna poeira via diretor")
	_check(director.camera_juice().get_trauma() == 0.0, "whoever tumbles shakes their own camera: the director does not do it twice")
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
	# Only a fall splashes (CONTRACTS 12): the count below is one effect for these five.
	for reason: BodySnapshot.Move in BodySnapshot.Move.values():
		arena.body_placed.emit(wizard, Vector3(2.0, 0.0, 2.0), reason)
	broom.anchor_engaged.emit()
	_check(director.get_child_count() == before + 5, "2 tombos, anel, abismo e ancora spawnam um efeito cada (%d)"
			% (director.get_child_count() - before))
	director.set_turbo(true, 1.0)
	var trail: BroomTurbo = broom.get_node("BroomTurbo") as BroomTurbo
	_check(trail != null and trail.is_playing(), "set_turbo liga o rastro na vassoura")
	director.set_turbo(false)
	_test_hits(director, broom, camera)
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
	for node: Node in [director, wizard, wizard_p2, arena, broom, camera]:
		node.queue_free()
	await process_frame
func _check(condition: bool, label: String) -> void:
	if condition:
		_passed += 1
		print("PASS: " + label)
	else:
		_failed += 1
		push_error("FAIL: " + label)
