extends SceneTree # green: ^SFX FILES SUMMARY: [1-9][0-9]* passed, 0 failed
## The sound files of the bank, as the game plays them.
## Intent: docs/PROGRESS.md M4.7b ("trocar as 53 receitas de tempo de execução que não soam
## finais por OGG em assets/audio/", "zero estouro" and a peak rule for short sounds).
## Their loudness is measured where they are made, by tools/audio/build_sfx.py.
## Run: godot --headless --path . --script res://tests/sfx_files_check.gd

const BANK: SfxBankData = preload("res://data/audio/sfx_bank.tres")
## The rule for short sounds (docs/contracts/10-assets.md): a peak of -3 dBFS. Reading the
## samples misses what lies between them, so as low as -5 dBFS passes.
const SHORT_SEC: float = 0.4
const SHORT_PEAK_LOWEST: float = 0.56
const SHORT_PEAK_HIGHEST: float = 0.8
## Frames looked at on each side of where a loop goes round.
const SEAM: int = 64

var _passed: int = 0
var _failed: int = 0
var _audio: AudioManagerNode


func _initialize() -> void:
	call_deferred(&"_run")


func _run() -> void:
	_audio = root.get_node(^"AudioManager") as AudioManagerNode
	_test_files()
	print("SFX FILES SUMMARY: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _test_files() -> void:
	var made: Dictionary[int, StringName] = {}
	var holder: Node3D = Node3D.new()
	root.add_child(holder)
	for sound: SfxData in BANK.sounds:
		_check(not sound.streams.is_empty(), "%s has a file" % sound.id)
		var played: AudioStreamRandomizer = _audio.player_on(sound.id, holder).stream as AudioStreamRandomizer
		for take: int in sound.streams.size():
			var file: String = sound.streams[take].resource_path.get_file()
			var stream: AudioStreamOggVorbis = played.get_stream(take) as AudioStreamOggVorbis
			_check(file.begins_with("sfx_%s" % sound.id) and stream.loop == sound.loop,
					"%s is a file of %s and loops only if it does" % [file, sound.id])
			var length: int = int(stream.get_length() * AudioServer.get_mix_rate())
			var samples: PackedVector2Array = _decoded(stream, length)
			var peak: float = 0.0
			var energy: float = 0.0
			for frame: Vector2 in samples:
				peak = maxf(peak, absf(frame.x))
				energy += frame.x * frame.x
			_check(peak <= 0.891 and sqrt(energy / length) > 0.02,
					"%s can be heard and stays under -1 dBFS (peak %.3f)" % [file, peak])
			if stream.get_length() < SHORT_SEC:
				_check(peak >= SHORT_PEAK_LOWEST and peak <= SHORT_PEAK_HIGHEST,
						"%s is short and peaks near -3 dBFS (%.3f)" % [file, peak])
			var digest: int = hash(samples)
			_check(not made.has(digest), "%s sounds like no other" % file)
			made[digest] = sound.id
			if sound.loop:
				var seam: float = _biggest_step(_decoded(stream, length + SEAM), length - SEAM, length + SEAM)
				var within: float = _biggest_step(samples, SEAM, length - SEAM)
				_check(seam <= within, "%s repeats without a click (step of %.3f, %.3f within)"
						% [file, seam, within])
	holder.free()


## The first `frames` of the file as the game mixes it, going round again if it loops.
func _decoded(stream: AudioStream, frames: int) -> PackedVector2Array:
	var playback: AudioStreamPlayback = stream.instantiate_playback()
	playback.start()
	return playback.mix_audio(1.0, frames)


func _biggest_step(samples: PackedVector2Array, from: int, to: int) -> float:
	var step: float = 0.0
	for i: int in range(from, to - 1):
		step = maxf(step, absf(samples[i + 1].x - samples[i].x))
	return step


func _check(condition: bool, label: String) -> void:
	if condition:
		_passed += 1
		print("PASS: %s" % label)
	else:
		_failed += 1
		push_error("FAIL: %s" % label)
