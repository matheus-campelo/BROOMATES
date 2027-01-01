extends SceneTree # seconds: 9 # green: ^ACOUSTICS SUMMARY: [1-9][0-9]* passed, 0 failed
## The echo of each place, the voice behind a shut door, and the ceiling of the mix with four
## players and their voices.
## Intent: docs/PROGRESS.md M4.7a ("zonas de eco com Area3D (corredor, câmara fria,
## escritório, céu aberto) para efeitos e voz espacial" and "teste com 4 jogadores e voz sem
## passar do teto de volume") and issue 86 (a voice is muffled through a closed door).
## Run: godot --headless --path . --script res://tests/acoustics_check.gd

const MODULES: String = "res://scenes/world/modules/"
const COLD_ROOM: PackedScene = preload(MODULES + "module_06_cold_storage.tscn")
const VOICE_SCENE: PackedScene = preload("res://scenes/voice/wizard_voice.tscn")
## The place of each module; the parking lot is under the sky.
const PLACES: Dictionary[String, StringName] = {
	"module_01_parking_lot": &"Voice", "module_02_entrance": &"VoiceAisle",
	"module_03_aisle_a": &"VoiceAisle", "module_04_aisle_b": &"VoiceAisle",
	"module_05_aisle_c": &"VoiceAisle", "module_06_cold_storage": &"VoiceCold",
	"module_07_stockroom": &"VoiceAisle", "module_08_checkouts": &"VoiceAisle",
	"module_09_manager_office": &"VoiceOffice", "module_10_loading_dock": &"VoiceAisle",
}
const CRASH: Array[StringName] = [&"tumble", &"effort_grunt", &"hat_detach", &"beard_detach"]
## -1 dBFS, and as much again as reading it can be off.
const CEILING: float = 0.9
## The tone of a scream, and one of its overtones, among those that make words clear.
const LOW_HZ: float = 441.0
const HIGH_HZ: float = 3087.0

var _passed: int = 0
var _failed: int = 0
var _audio: AudioManagerNode


func _initialize() -> void:
	call_deferred(&"_run")


func _run() -> void:
	_audio = root.get_node(^"AudioManager") as AudioManagerNode
	var ears: Camera3D = Camera3D.new()
	ears.position = Vector3(0.0, 1.5, 1.5)
	root.add_child(ears)
	ears.make_current()
	await _every_place_has_its_echo()
	var room: Node3D = COLD_ROOM.instantiate() as Node3D
	root.add_child(room)
	await _sounds_echo_only_inside()
	await _a_shut_door_takes_the_treble_of_a_voice()
	for bus: StringName in [&"VoiceCold", &"VoiceMuffled"]:
		await _four_players_and_their_voices_stay_under_the_ceiling(bus)
	room.free()
	print("ACOUSTICS SUMMARY: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _every_place_has_its_echo() -> void:
	for module: String in PLACES:
		var room: Node3D = (load(MODULES + module + ".tscn") as PackedScene).instantiate() as Node3D
		room.position = Vector3(40.0, 0.0, -20.0)
		root.add_child(room)
		await process_frame
		var bus: StringName = AcousticZone.voice_bus_at(self, room.to_global(Vector3(3.0, 0.1, -3.0)))
		var above: StringName = AcousticZone.voice_bus_at(self, room.to_global(Vector3(0.0, 9.0, 0.0)))
		_check(bus == PLACES[module] and above == &"Voice",
				"a voice in %s is on %s, and over its roof on Voice (%s, %s)" % [module, PLACES[module], bus, above])
		room.free()


func _sounds_echo_only_inside() -> void:
	# Out first: the tail of an echo would still ring on the bus.
	for place: Array in [[Vector3(0.0, 1.0, 20.0), false], [Vector3(0.0, 1.0, 0.0), true]]:
		var ear: AudioEffectCapture = _listen(&"ReverbCold")
		await _physics_frames(2)
		_audio.play_at(&"tumble", place[0])
		await create_timer(0.6).timeout
		var peak: float = _peak(&"ReverbCold", ear)
		_check((peak > 0.01) == bool(place[1]),
				"a tumble %s the cold room %s its echo (%.3f)" % ["in" if place[1] else "outside",
				"has" if place[1] else "has none of", peak])


func _a_shut_door_takes_the_treble_of_a_voice() -> void:
	var lost_db: Array[float] = [0.0, 0.0]
	for bus: StringName in [&"Voice", &"VoiceMuffled"]:
		var voice: WizardVoice = _scream(0.0, bus)
		await create_timer(0.2).timeout
		var ear: AudioEffectCapture = _listen(&"Voice")
		await create_timer(0.5).timeout
		var heard: PackedVector2Array = _heard(&"Voice", ear)
		voice.free()
		for tone: int in 2:
			lost_db[tone] = _db_at([LOW_HZ, HIGH_HZ][tone], heard) - lost_db[tone]
	_check(lost_db[0] > -6.0 and lost_db[1] < -20.0,
			"a shut door takes the treble of a voice and leaves the bass (%.1f and %.1f dB)" % [lost_db[1], lost_db[0]])


## The worst case: all four thrown off at once in the room with the most echo, the other
## three screaming as loud as a voice can be set.
func _four_players_and_their_voices_stay_under_the_ceiling(voice_bus: StringName) -> void:
	var ear: AudioEffectCapture = _listen(&"Master")
	for player: int in 3:
		_scream(-1.0 + player, voice_bus).volume = 2.0
	for wizard: int in 4:
		for sfx_id: StringName in CRASH:
			_audio.play_at(sfx_id, Vector3(-1.5 + wizard, 0.8, 0.0))
	await create_timer(1.0).timeout
	var peak: float = _peak(&"Master", ear)
	_check(peak > 0.5 and peak <= CEILING,
			"four players and their voices on %s do not clip (peak %.3f)" % [voice_bus, peak])
	for voice: Node in root.find_children("*", "AudioStreamPlayer3D", false, false):
		voice.free()


func _scream(x_m: float, bus: StringName) -> WizardVoice:
	var voice: WizardVoice = VOICE_SCENE.instantiate() as WizardVoice
	root.add_child(voice)
	voice.stream = _full_scale_tone()
	voice.bus = bus
	voice.position = Vector3(x_m, 1.5, 0.5)
	voice.play()
	return voice


## One second of a 441 Hz square wave at full scale.
func _full_scale_tone() -> AudioStreamWAV:
	var data: PackedByteArray = PackedByteArray()
	data.resize(44100 * 2)
	for frame: int in 44100:
		data.encode_s16(frame * 2, 32767 if (frame / 50) % 2 == 0 else -32767)
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 44100
	stream.data = data
	return stream


## After the effects of the bus, the limiter of the Master one among them.
func _listen(bus_name: StringName) -> AudioEffectCapture:
	var ear: AudioEffectCapture = AudioEffectCapture.new()
	ear.buffer_length = 3.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index(bus_name), ear)
	return ear


## What the ear took in, which ends its listening.
func _heard(bus_name: StringName, ear: AudioEffectCapture) -> PackedVector2Array:
	var bus: int = AudioServer.get_bus_index(bus_name)
	AudioServer.remove_bus_effect(bus, AudioServer.get_bus_effect_count(bus) - 1)
	return ear.get_buffer(ear.get_frames_available())


func _peak(bus_name: StringName, ear: AudioEffectCapture) -> float:
	var peak: float = 0.0
	for frame: Vector2 in _heard(bus_name, ear):
		peak = maxf(peak, maxf(absf(frame.x), absf(frame.y)))
	return peak


## How loud one pitch is in it.
func _db_at(pitch_hz: float, heard: PackedVector2Array) -> float:
	var wave: Vector2 = Vector2.ZERO
	for at: int in heard.size():
		wave += Vector2.from_angle(TAU * pitch_hz * at / AudioServer.get_mix_rate()) * heard[at].x
	return linear_to_db(wave.length() / heard.size())


func _physics_frames(count: int) -> void:
	for tick: int in count:
		await physics_frame


func _check(condition: bool, label: String) -> void:
	if condition:
		_passed += 1
		print("PASS: %s" % label)
	else:
		_failed += 1
		push_error("FAIL: %s" % label)
