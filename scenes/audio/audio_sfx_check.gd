extends SceneTree
## Teste headless do juice sonoro procedural (ONDA 1, frente audio).
## Rodar: godot --headless --path . --script res://scenes/audio/audio_sfx_check.gd
## Valida: >=10 sons distintos, pico sem clipping, RMS audivel, disparo de
## cada som pelo AudioDirector, loop de turbo e binds com o game_world.

const BANK: SfxBankData = preload("res://data/audio/sfx_bank.tres")
const DIRECTOR_SCENE: PackedScene = preload("res://scenes/audio/audio_director.tscn")
const GAME_WORLD: PackedScene = preload("res://scenes/main/game_world.tscn")
const EXPECTED: Array[StringName] = [&"footstep", &"jump", &"land", &"tumble",
	&"hat_detach", &"beard_detach", &"grab", &"throw", &"board", &"disembark",
	&"turbo_loop", &"ring_success", &"anchor", &"anchor_release", &"abyss_return",
	&"bell", &"ui_click", &"ui_denied", &"ui_confirm", &"effort_grunt", &"effort_light"]

var _passed: int = 0
var _failed: int = 0
var _played: Array[StringName] = []


func _initialize() -> void:
	call_deferred(&"_run")


func _run() -> void:
	_test_recipes()
	var director: AudioDirector = DIRECTOR_SCENE.instantiate() as AudioDirector
	root.add_child(director)
	await process_frame
	director.sfx_played.connect(func(sfx_id: StringName) -> void: _played.append(sfx_id))
	await _test_play_all(director)
	_test_buses_beds_ui(director)
	_test_next_scene(director)
	await _test_turbo(director)
	await _test_bind_world(director)
	print("SUMMARY: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _test_recipes() -> void:
	_assert(BANK.recipes.size() >= 10, "banco tem >=10 receitas (%d)" % BANK.recipes.size())
	var hashes: Dictionary = {}
	for expected_id: StringName in EXPECTED:
		_assert(BANK.get_recipe(expected_id) != null, "receita existe: %s" % expected_id)
	for recipe: SfxRecipeData in BANK.recipes:
		var samples: PackedFloat32Array = SfxSynth.render_samples(recipe, 4242)
		var peak: float = SfxSynth.peak_of(samples)
		var rms: float = SfxSynth.rms_of(samples)
		var stream: AudioStreamWAV = SfxSynth.render(recipe, 4242)
		var digest: int = hash(stream.data)
		print("SFX %-14s dur=%.2fs peak=%.3f (%.1f dBFS) rms=%.3f vol=%.0f dB loop=%s" % [
			recipe.id, recipe.duration_sec, peak, linear_to_db(maxf(peak, 0.0001)),
			rms, recipe.volume_db, recipe.loop])
		_assert(peak <= 0.891, "%s sem clipping (peak %.3f <= 0.89)" % [recipe.id, peak])
		_assert(absf(peak - recipe.peak_target) < 0.02,
			"%s pico normalizado no alvo %.2f" % [recipe.id, recipe.peak_target])
		_assert(rms > 0.02, "%s RMS audivel (%.3f > 0.02)" % [recipe.id, rms])
		_assert(not hashes.has(digest), "%s waveform distinta das demais" % recipe.id)
		hashes[digest] = recipe.id
		if recipe.loop:
			_assert(stream.loop_mode == AudioStreamWAV.LOOP_FORWARD
				and stream.loop_end == samples.size(), "%s loop forward configurado" % recipe.id)
			var seam: float = absf(samples[0] - samples[samples.size() - 1])
			_assert(seam < 0.25, "%s emenda do loop suave (salto %.3f)" % [recipe.id, seam])


func _test_play_all(director: AudioDirector) -> void:
	for sfx_id: StringName in EXPECTED:
		if sfx_id == &"turbo_loop":
			continue
		var ok: bool = director.play_at(sfx_id, Vector3(1.0, 1.0, 0.0), 1.0)
		_assert(ok, "dispara sem erro: %s" % sfx_id)
		await process_frame
	for variant: int in 4:
		_assert(director.play_footstep(Vector3.ZERO, 1.0 + 0.2 * float(variant)),
			"passo variante %d dispara" % variant)
	_assert(not director.play_at(&"nao_existe", Vector3.ZERO),
		"id desconhecido retorna false (sem crash)")
	_assert(_played.size() >= EXPECTED.size() - 1 + 4,
		"sinal sfx_played emitido em cada disparo (%d)" % _played.size())
	var assigned: int = 0
	for child: Node in director.get_children():
		var player: AudioStreamPlayer3D = child as AudioStreamPlayer3D
		if player != null and player.stream != null:
			assigned += 1
	_assert(assigned >= 10, "pool com streams atribuidos (%d players)" % assigned)


func _test_buses_beds_ui(director: AudioDirector) -> void:
	for bus_name: StringName in [&"SFX", &"Ambience", &"Music", &"UI", &"Voice"]:
		_assert(AudioServer.get_bus_index(bus_name) > 0, "bus existe: %s" % bus_name)
	var turbo: AudioStreamPlayer3D = director.get_node(^"TurboLoop") as AudioStreamPlayer3D
	_assert(turbo != null and turbo.bus == &"SFX", "turbo no bus SFX")
	_assert(director.beds_playing(), "ambience+music procedurais tocando")
	_assert(director.play_ui(&"ui_click", 0.8), "play_ui dispara no bus UI")
	_assert(AudioDirector.speed_ratio_for(1.5, 10.0) == 0.0
			and AudioDirector.speed_ratio_for(10.0, 10.0) == 1.0
			and AudioDirector.speed_ratio_for(5.75, 10.0) > 0.45,
			"amount do turbo e funcao da velocidade")


## The menu and the arena have a director each, and making the sounds again would freeze
## the screen on the way from one to the other.
func _test_next_scene(director: AudioDirector) -> void:
	var next: AudioDirector = DIRECTOR_SCENE.instantiate() as AudioDirector
	root.add_child(next)
	var remade: Array[StringName] = director.sfx_ids().filter(func(id: StringName) -> bool:
		return next.get_stream(id) != director.get_stream(id))
	_assert(remade.is_empty(), "the next scene plays the same sounds, not made again (%s)" % [remade])
	for bed: String in ["AudioMix/AmbienceLoop", "AudioMix/MusicLoop"]:
		_assert(next.get_node(bed).get("stream") == director.get_node(bed).get("stream"),
				"the next scene plays the same %s, not made again" % bed)
	next.free()


func _test_turbo(director: AudioDirector) -> void:
	director.auto_turbo = false
	director.set_turbo(true, 1.0)
	await create_timer(0.6).timeout
	var turbo: AudioStreamPlayer3D = director.get_node(^"TurboLoop") as AudioStreamPlayer3D
	_assert(director.is_turbo_active(), "turbo ativo apos set_turbo(true)")
	_assert(turbo != null and turbo.stream != null and turbo.volume_db > -30.0,
		"turbo com stream e volume subindo (%.1f dB, playing=%s)"
		% [turbo.volume_db if turbo != null else -99.0,
			turbo.playing if turbo != null else false])
	director.set_turbo(false)
	await create_timer(0.8).timeout
	_assert(not director.is_turbo_active() and not turbo.playing,
		"turbo para com fade apos set_turbo(false)")


func _test_bind_world(director: AudioDirector) -> void:
	var world: Node3D = GAME_WORLD.instantiate() as Node3D
	root.add_child(world)
	await process_frame
	await physics_frame
	var binds: int = director.bind_world(world)
	_assert(binds == 8, "bind_world liga P1+P2+broom/arena (%d)" % binds)
	_assert(director.bound_wizard_count() == 2, "audio com paridade P2 (2 magos)")
	_assert(director.bind_world(world) == 8 and director.bound_wizard_count() == 2,
			"bind_world idempotente (sem duplicar P2)")
	_played.clear()
	# Emite os sinais direto (duck-typed): testa a fiacao do director sem
	# depender do estado interno de gameplay de outras frentes.
	var wizard: CharacterBody3D = world.get_node(^"WizardPlayer") as CharacterBody3D
	var dummy_prop: Node3D = Node3D.new()
	world.add_child(dummy_prop)
	wizard.emit_signal(&"tumble_started", 1.6, Vector3.BACK)
	wizard.emit_signal(&"cosmetic_detached", &"hat", dummy_prop)
	wizard.emit_signal(&"cosmetic_detached", &"beard", dummy_prop)
	var arena: Node = world.get_node(^"GreyboxArena")
	arena.emit_signal(&"ring_passed", 0, wizard)
	arena.emit_signal(&"body_returned", wizard, wizard.global_position)
	var broom: Node = world.get_node(^"Broom")
	broom.emit_signal(&"anchor_engaged")
	broom.emit_signal(&"anchor_released")
	var seat: Node = wizard.get_node(^"SeatController")
	seat.emit_signal(&"boarded", 0)
	seat.emit_signal(&"disembarked")
	var hands: Node = wizard.get_node(^"HandsController")
	var box: RigidBody3D = world.get_node(^"TestLightBox") as RigidBody3D
	hands.emit_signal(&"item_grabbed", box, 0)
	# Paridade P2: tombo/assento/maos do segundo mago tambem soam.
	var p2: CharacterBody3D = world.get_node(^"WizardPlayerP2") as CharacterBody3D
	p2.emit_signal(&"tumble_started", 1.6, Vector3.BACK)
	var p2_seat: Node = p2.get_node(^"SeatController")
	p2_seat.emit_signal(&"boarded", 1)
	p2_seat.emit_signal(&"board_denied", &"no_anchored_broom_in_range")
	var p2_hands: Node = p2.get_node(^"HandsController")
	p2_hands.emit_signal(&"item_grabbed", box, 2)
	await process_frame
	for expected_id: StringName in [&"tumble", &"hat_detach", &"beard_detach",
			&"ring_success", &"abyss_return", &"anchor", &"anchor_release",
			&"board", &"disembark", &"grab", &"effort_grunt", &"ui_confirm",
			&"ui_denied", &"ui_click"]:
		_assert(_played.has(expected_id), "bind dispara %s (ouvidos: %s)"
			% [expected_id, ", ".join(_played)])
	# Amount = velocidade, nao carga: carga baixa+rapido = amount alto;
	# carga cheia+lento = amount baixo.
	var broom_body: RigidBody3D = broom as RigidBody3D
	broom_body.linear_velocity = Vector3(10.0, 0.0, 0.0)
	broom.emit_signal(&"turbo_state_changed", 0.05, true, false)
	director._process(0.016)
	_assert(director.get_turbo_amount() > 0.9,
			"turbo amount segue velocidade (carga 0.05, amount %.2f)" % director.get_turbo_amount())
	broom_body.linear_velocity = Vector3(2.0, 0.0, 0.0)
	broom.emit_signal(&"turbo_state_changed", 0.95, true, false)
	director._process(0.016)
	_assert(director.get_turbo_amount() < 0.1,
			"turbo amount ignora carga cheia (amount %.2f)" % director.get_turbo_amount())
	world.queue_free()
	await process_frame


func _assert(condition: bool, label: String) -> void:
	if condition:
		_passed += 1
		print("PASS: %s" % label)
	else:
		_failed += 1
		push_error("FAIL: %s" % label)
