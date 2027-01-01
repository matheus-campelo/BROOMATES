extends NightCheck # green: ^STORM SUMMARY: [1-9][0-9]* passed, 0 failed
## The last minute before the Arcane Storm, on the island: the light goes little by little and
## never as far as a blackout, and the ambience turns into a distorted hum, until they are home.
## Intent: issue 84, "distorção progressiva no áudio ambiente de supermercado até um zumbido tenso
## antes da chegada da Sombra de Fenda" and "rampa sutil de escuridão/atmosfera (sem bloquear
## leitura e respeitando o preset gráfico baixo)". tests/expedition_check.gd has that every
## game is as dark, and tests/radio_check.gd what the radio says.
## Run: godot --headless --path . --script res://tests/storm_build_up_check.gd

const BLACKOUT: Environment = preload("res://assets/environments/blackout_env.tres")
const IN_THE_LOT: Vector3 = Vector3(-4.0, 0.05, 9.0)
## AudioMix takes 1.5 s to follow and begins up to three frames late, each of 8 ticks at most.
const FOLLOW_S: float = 2.0
const ALIKE: float = 0.05
## Far longer than a take, which a slow computer mixes late.
const TAKE_S: float = 60.0

var _radios: Array[AudioStreamPlayer3D] = []


func _run() -> void:
	await _open_island()
	await _moor_at_the_island()
	_arena.place(_wizard, _lot(IN_THE_LOT), BodySnapshot.Move.LAID_OUT)
	for radio: Node in get_nodes_in_group(RadioFenda.RADIOS):
		_radios.append_array(radio.find_children("*", "AudioStreamPlayer3D", true, false))
	await create_timer(FOLLOW_S).timeout
	await _the_light_goes()
	await _the_ambience_turns_into_a_hum()
	await _close_island("STORM")


func _the_light_goes() -> void:
	var calm: Vector2 = await _light_at(200)
	_equal(await _light_at(60), calm, "a minute before the storm the light is still that of the island")
	var steps: Array[Vector2] = [calm]
	for seconds: int in [45, 30, 15, 0]:
		steps.append(await _light_at(seconds))
	_equal(range(1, steps.size()).all(func(index: int) -> bool:
		return steps[index].x < steps[index - 1].x and steps[index].y < steps[index - 1].y), true,
			"then the sun and the light of the sky go little by little: %s" % [steps])
	_equal(steps[-1].x > 0.0 and steps[-1].y > BLACKOUT.ambient_light_energy, true,
			"and with the storm there, there is more of both than in a blackout")
	current_scene.call(&"_select", "LOW")
	var low: Vector2 = await _light_at(0)
	var air: Environment = _air()
	_equal([low, air.ssao_enabled, air.volumetric_fog_enabled, air.fog_enabled, air.glow_enabled],
			[steps[-1], false, false, false, false], "the low preset is as dark, with nothing of what it turns off")
	current_scene.call(&"_select", "MEDIUM")
	_game.come_home()
	await _frames(2)
	_equal(_light(), calm, "it is over once they are home")


func _the_ambience_turns_into_a_hum() -> void:
	_game.start_night(1, 1)
	_game.depart()
	_game.call_storm(200.0)
	var heard: Array[Vector3] = []
	for seconds: int in [200, 30, 0]:
		await _jump_to(seconds)
		heard.append(await _listen())
	_equal([heard[1].x > heard[0].x * 1.5, heard[2].x > heard[1].x * 1.5], [true, true],
			"the ambience is louder in the last minute and again when the storm comes: %s" % [heard])
	_equal([heard[1].y < heard[0].y, heard[2].y < heard[1].y * 0.8], [true, true],
			"and more distorted, with its peaks nearer to its mean")
	_equal(heard[2].z > heard[0].z * 2.0, true, "the music of the radios goes further out of tune")
	_game.come_home()
	var home: Vector3 = await _listen()
	_equal([absf(home.x / heard[0].x - 1.0) < ALIKE, absf(home.y / heard[0].y - 1.0) < ALIKE], [true, true],
			"at home it is the ambience of before: %s" % home)


## As the host counts it down. MarketLight comes before StormBuildUp in the tree, so it shows
## what that says one frame later.
func _jump_to(seconds_left: int) -> void:
	_game.set(&"_storm_s", seconds_left + 0.01)
	await _ticks(2)
	await _frames(3)


func _light_at(seconds_left: int) -> Vector2:
	await _jump_to(seconds_left)
	return _light()


## The sun and the light of the sky. The clock runs on while it is read, so less than a second
## of it is left out.
func _light() -> Vector2:
	return Vector2((current_scene.get_node(^"Sun") as DirectionalLight3D).light_energy,
			_air().ambient_light_energy).snappedf(0.02)


func _air() -> Environment:
	return (current_scene.get_node(^"WorldEnvironment") as WorldEnvironment).environment


## How loud the ambience is, how far its peaks are above that, and how far the pitch of the
## radios swings. It swells along its loop, so only takes of the whole loop are alike. That is
## also longer than a swing of the radios.
func _listen() -> Vector3:
	await create_timer(FOLLOW_S).timeout
	var bus: int = AudioServer.get_bus_index(&"Ambience")
	var loop: AudioStreamPlayer = root.get_node(^"AudioManager").find_child("AmbienceLoop", true, false)
	var count: int = int(loop.stream.get_length() * AudioServer.get_mix_rate())
	var ear: AudioEffectCapture = AudioEffectCapture.new()
	ear.buffer_length = loop.stream.get_length() + 1.0
	AudioServer.add_bus_effect(bus, ear)
	var pitches: Array[float] = []
	await _until(func() -> bool:
		pitches.append(_radios[0].pitch_scale)
		return ear.get_frames_available() >= count, TAKE_S)
	var peak: float = 0.0
	var power: float = 0.0
	var frames: PackedVector2Array = ear.get_buffer(count)
	AudioServer.remove_bus_effect(bus, AudioServer.get_bus_effect_count(bus) - 1)
	for frame: Vector2 in frames:
		peak = maxf(peak, absf(frame.x))
		power += frame.x * frame.x
	var loud: float = sqrt(power / count)
	return Vector3(loud, peak / maxf(loud, 0.000001), pitches.max() - pitches.min())
