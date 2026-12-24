@abstract
class_name VoiceGamesCheck
extends GamesCheck
## Base of the checks in which players talk between real games on this computer: what
## is heard at the speakers, and the voice panel that the lobby and the match share.

## How long the recorded sentence takes, pauses included.
const SENTENCE_SEC: float = 1.66
## Quieter than anything somebody could hear.
const SILENT_DB: float = -70.0

var _probe: VoiceProbe = VoiceProbe.new()


func _add_probe() -> void:
	# Or this would change the choices of whoever runs it.
	VoiceSettings.file_path = "user://voice_check_%d.cfg" % OS.get_process_id()
	_probe.name = &"Probe"
	root.add_child(_probe)


func _end(suite: String) -> void:
	await _close_room()
	DirAccess.remove_absolute(VoiceSettings.file_path)
	_finish(suite)


## Waits until the player on `slot` is heard by exactly these ones.
func _hears(slot: int, listeners: Array[int], what: String) -> void:
	await _until(func() -> bool: return _probe.listeners(slot) == listeners)
	_equal(_probe.listeners(slot), listeners, what)


## How loud (RMS) the voices are at the speakers over one whole sentence. It takes
## every sample: the meter of a bus only knows the last mix, and slow frames skip many.
func _heard_db() -> float:
	await _wait(0.3)  # what was on its way before the change
	var heard: PackedVector2Array = await _what_plays(&"Voice", SENTENCE_SEC)
	var energy: float = 0.0
	for frame: Vector2 in heard:
		energy += frame.length_squared() / 2.0
	return linear_to_db(sqrt(energy / heard.size()))


func _what_plays(bus_name: StringName, sec: float) -> PackedVector2Array:
	var bus: int = AudioServer.get_bus_index(bus_name)
	var frames: int = int(sec * AudioServer.get_mix_rate())
	var ear: AudioEffectCapture = AudioEffectCapture.new()
	ear.buffer_length = sec * 2.0
	AudioServer.add_bus_effect(bus, ear)
	await _until(func() -> bool: return ear.get_frames_available() >= frames)
	AudioServer.remove_bus_effect(bus, AudioServer.get_bus_effect_count(bus) - 1)
	return ear.get_buffer(frames)


func _panel() -> VoicePanel:
	return current_scene.find_children("*", "VoicePanel", true, false)[0]


## Of the first friend on the list.
func _volume_slider() -> HSlider:
	return _panel().find_children("*", "HSlider", true, false)[0]


func _chip() -> String:
	var chip: VoiceChip = current_scene.find_children("*", "VoiceChip", true, false)[0]
	return (chip.get_node(^"Text/State") as Label).text
