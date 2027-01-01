extends SceneTree # order: 9 # green: ^SUMMARY: [1-9][0-9]* passed, 0 failed
## The sound base of M2.8 (docs/PROGRESS.md): every sound goes through AudioManager, the
## essential ones are there, and nothing clips. And its captions of M2.13: what falls,
## toots or breaks is written too.
## Intent of the captions of enemies and of the spilled load: docs/PROGRESS.md M4.7a ("cada
## evento crítico (tombo, buzina, Fiscal, passo do Manequim, Sombra, quebra de item) com som
## espacial e legenda" and "sinais silenciosos da cesta com som", issue 98).
## Run: godot --headless --path . --script res://scenes/audio/audio_sfx_check.gd

const BANK: SfxBankData = preload("res://data/audio/sfx_bank.tres")
const GAME_WORLD: PackedScene = preload("res://scenes/main/game_world.tscn")
## The list of M2.8, sound by sound.
const ESSENTIAL: Array[StringName] = [&"tumble", &"hat_bounce", &"arcane_horn",
	&"fragile_impact", &"spring", &"spell_copy", &"jump", &"land"]
## What each of the four wizards asks for when all are thrown off the broom.
const CRASH: Array[StringName] = [&"tumble", &"effort_grunt", &"hat_detach", &"beard_detach"]
## -1 dBFS, and as much again as reading it can be off.
const CEILING: float = 0.9
const LOUD: float = 0.5

var _passed: int = 0
var _failed: int = 0
var _heard: Array[StringName] = []
var _audio: AudioManagerNode


func _initialize() -> void:
	call_deferred(&"_run")


func _run() -> void:
	_audio = root.get_node(^"AudioManager") as AudioManagerNode
	_audio.sfx_played.connect(_heard.append)
	_test_recipes()
	_test_essentials()
	_test_captions()
	await _test_crash()
	await _test_arena()
	print("SUMMARY: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _test_recipes() -> void:
	var made: Dictionary[int, StringName] = {}
	for recipe: SfxRecipeData in BANK.recipes:
		var samples: PackedFloat32Array = SfxSynth.render_samples(recipe, 4242)
		var peak: float = SfxSynth.peak_of(samples)
		var rms: float = SfxSynth.rms_of(samples)
		print("SFX %-14s dur=%.2fs peak=%.3f rms=%.3f vol=%.0f dB" % [
			recipe.id, recipe.duration_sec, peak, rms, recipe.volume_db])
		_check(absf(peak - recipe.peak_target) < 0.02 and peak <= 0.891,
			"%s peaks where its recipe says, under -1 dBFS (%.3f)" % [recipe.id, peak])
		_check(rms > 0.02, "%s can be heard (RMS %.3f)" % [recipe.id, rms])
		var digest: int = hash(samples)
		_check(not made.has(digest), "%s sounds like no other" % recipe.id)
		made[digest] = recipe.id
		if recipe.loop:
			var seam: float = absf(samples[0] - samples[samples.size() - 1])
			_check(seam < 0.25, "%s repeats without a click (jump of %.3f)" % [recipe.id, seam])


func _test_essentials() -> void:
	for sfx_id: StringName in ESSENTIAL:
		_heard.clear()
		var before: int = _voices_playing()
		_check(_audio.play_at(sfx_id, Vector3.ZERO) and _heard == [sfx_id]
				and _voices_playing() == before + 1, "%s plays in the world" % sfx_id)
	_check(not _audio.play_at(&"no_such_sound", Vector3.ZERO),
			"a sound that is not in the bank answers false")


func _test_captions() -> void:
	var read: Array = []
	var note: Callable = func(caption: String, at: Vector3) -> void: read.append([caption, at])
	_audio.caption_heard.connect(note)
	for sfx_id: StringName in [&"tumble", &"jump", &"arcane_horn", &"land", &"fragile_impact", &"cargo_lost"]:
		_audio.play_at(sfx_id, Vector3.LEFT)
	var others: Array = [&"inspector_whistle", &"seizure_stamp", &"mannequin_step", &"rift_whisper"]
	for sfx_id: StringName in others:
		_audio.play_at(sfx_id, Vector3.LEFT)
	_audio.caption_heard.disconnect(note)
	var of_enemies: Array = read.slice(4)
	read.resize(4)
	_check(of_enemies == [["Apito do Fiscal", Vector3.LEFT], ["Carimbo de apreensão", Vector3.LEFT],
			["Passo de manequim", Vector3.LEFT], ["Sombra de Fenda", Vector3.LEFT]],
			"the Inspector, the Mannequin's step and the Shadow have words and a place (%s)" % [of_enemies])
	_check(read == [["Tombo", Vector3.LEFT], ["Buzina", Vector3.LEFT], ["Algo quebrou", Vector3.LEFT],
			["Carga caiu", Vector3.LEFT]], "a tumble, the horn, a breakage and lost cargo have words and a place, a jump and a landing have none (%s)" % [read])


## The loudest moment of the game, heard from one metre away.
func _test_crash() -> void:
	await _wait_until(func() -> bool: return _voices_playing() == 0, 4.0)
	var camera: Camera3D = Camera3D.new()
	camera.position = Vector3(0.0, 0.8, 1.0)
	root.add_child(camera)
	camera.make_current()
	var capture: AudioEffectCapture = AudioEffectCapture.new()
	capture.buffer_length = 2.0
	AudioServer.add_bus_effect(0, capture)
	_audio.play_at(&"anchor", Vector3.ZERO)
	for wizard: int in 4:
		for sfx_id: StringName in CRASH:
			_audio.play_at(sfx_id, Vector3(-1.5 + wizard, 0.8, 0.0))
	_check(_voices_playing() == 17,
			"four wizards thrown off at once: none of the 17 sounds is cut (%d play)"
			% _voices_playing())
	await create_timer(1.0).timeout
	var peak: float = 0.0
	for frame: Vector2 in capture.get_buffer(capture.get_frames_available()):
		peak = maxf(peak, maxf(absf(frame.x), absf(frame.y)))
	_check(peak > LOUD and peak <= CEILING, "and the mix does not clip (peak %.3f)" % peak)
	AudioServer.remove_bus_effect(0, AudioServer.get_bus_effect_count(0) - 1)
	camera.free()


func _test_arena() -> void:
	var world: Node3D = GAME_WORLD.instantiate() as Node3D
	root.add_child(world)
	await process_frame
	await physics_frame
	for bus: StringName in [&"Music", &"Ambience"]:
		var playing: Array[Node] = root.find_children("*", "AudioStreamPlayer", true, false).filter(
				func(player: AudioStreamPlayer) -> bool: return player.bus == bus and player.playing)
		_check(playing.size() == 1, "one %s with an arena open (%d play)" % [bus, playing.size()])
	_test_events(world)
	_test_spill(world)
	await _test_hat_bounce(world)
	world.queue_free()
	await process_frame


## Both wizards of the arena, the broom and the arena itself are heard.
func _test_events(world: Node3D) -> void:
	var box: RigidBody3D = world.get_node(^"TestLightBox") as RigidBody3D
	var broom: Broom = world.get_node(^"Broom") as Broom
	var arena: GreyboxArena = world.get_node(^"GreyboxArena") as GreyboxArena
	for wizard_name: String in ["WizardPlayer", "WizardPlayerP2"]:
		var wizard: WizardPlayer = world.get_node(wizard_name) as WizardPlayer
		var seat: SeatController = SeatController.of(wizard)
		var hands: CarryHands = CarryHands.of(wizard)
		_expect(wizard.tumble_started, [1.6, Vector3.BACK], [&"tumble", &"effort_grunt"])
		_expect(wizard.tumble_ended, [], [&"land"])
		_expect(seat.boarded, [0], [&"board", &"ui_confirm"])
		_expect(seat.disembarked, [], [&"disembark", &"ui_click"])
		_expect(seat.board_denied, [&"no_anchored_broom_in_range"], [&"ui_denied"])
		_expect(hands.item_grabbed, [box, 0], [&"grab", &"effort_light"])
		_expect(hands.item_grabbed, [box, 2], [&"grab", &"effort_grunt"])
	_expect(broom.anchor_engaged, [], [&"anchor"])
	_expect(broom.anchor_released, [], [&"anchor_release"])
	_expect(broom.get_horn().blown, [], [&"arcane_horn"])
	_expect(broom.get_cargo().cargo_slid, [false], [&"cargo_lost"])
	_expect(broom.get_cargo().cargo_slid, [true], [&"effort_grunt"])
	_expect(broom.turbo_state_changed, [0.0, false, true], [&"ui_denied"])
	_expect(broom.turbo_state_changed, [0.1, false, true], [])
	_expect(arena.ring_passed, [0, broom], [&"ring_success"])
	# The ask behind CONTRACTS 12: only a fall is heard, never another instant move.
	for reason: BodySnapshot.Move in BodySnapshot.Move.values():
		var heard: Array[StringName] = []
		if reason == BodySnapshot.Move.FELL:
			heard.append(&"abyss_return")
		_expect(arena.body_placed, [broom, Vector3.ZERO, reason], heard)


## A hard landing empties the basket through the basket's own rules, not a knock's.
func _test_spill(world: Node3D) -> void:
	var box: RigidBody3D = world.get_node(^"TestLightBox") as RigidBody3D
	var broom: Broom = world.get_node(^"Broom") as Broom
	broom.get_cargo().deposit(box, broom.global_position + Vector3.LEFT)
	_heard.clear()
	broom.get_cargo().spill_all(Vector3.ZERO)
	_check(_heard == [&"cargo_lost"], "a load that a hard landing throws out is heard (%s)" % [_heard])


## GDD 7: a falling hat is heard, and only when it hits something.
func _test_hat_bounce(world: Node3D) -> void:
	_heard.clear()
	(world.get_node(^"WizardPlayer") as WizardPlayer).trigger_tumble(Vector3.UP * 2.0, 1.6, true)
	await create_timer(0.5).timeout
	_check(_heard.has(&"hat_detach") and not _heard.has(&"hat_bounce"),
			"a tumble throws the hat, silent while it flies")
	var hat: DetachedProp = get_first_node_in_group(&"detached_cosmetic") as DetachedProp
	hat.linear_velocity = Vector3.DOWN * 9.0
	await physics_frame
	(world.get_node(^"GreyboxArena") as GreyboxArena).queue_return(hat)
	for tick: int in 3:
		await physics_frame
	_check(not _heard.has(&"hat_bounce"), "and when the arena stops its fall to put it back")
	await _wait_until(func() -> bool: return _heard.count(&"hat_bounce") >= 2, 4.0)
	_check(_heard.count(&"hat_bounce") >= 2, "the hat and the beard are heard hitting the ground")


func _expect(event: Signal, details: Array, sounds: Array[StringName]) -> void:
	_heard.clear()
	event.emit.callv(details)
	_check(_heard == sounds, "%s.%s%s sounds as %s (%s)" % [
			event.get_object().get(&"name"), event.get_name(), details, sounds, _heard])


func _voices_playing() -> int:
	return _audio.find_children("*", "AudioStreamPlayer3D", true, false).filter(
			func(voice: AudioStreamPlayer3D) -> bool: return voice.playing).size()


func _wait_until(is_done: Callable, limit_sec: float) -> void:
	var deadline: int = Time.get_ticks_msec() + int(limit_sec * 1000.0)
	while not bool(is_done.call()) and Time.get_ticks_msec() < deadline:
		await process_frame


func _check(condition: bool, label: String) -> void:
	if condition:
		_passed += 1
		print("PASS: %s" % label)
	else:
		_failed += 1
		push_error("FAIL: %s" % label)
