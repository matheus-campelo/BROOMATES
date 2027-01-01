extends VoiceGamesCheck # seconds: 30 # green: ^VOICE PACKETS SUMMARY: [1-9][0-9]* passed, 0 failed
## What anybody in the room can send as voice (CONTRACTS 7.4). This process hosts and
## two guests talk from real games on this computer.
## Run: godot --headless --path . --script res://tests/voice_packets_check.gd


func _play() -> void:
	await _open_game(1)
	current_scene.call(&"_depart")
	await _until(func() -> bool: return _probe.in_arena() == [0, 1], ARENA_SEC)
	await _open_game(2)
	await _sounds_that_opus_cannot_read_end_only_that_sentence()
	# Last: the sounds left over from a forged sentence spoil the next one of who sent them.
	await _forged_packets_do_not_reach_the_decoder()
	await _end("VOICE PACKETS")


## CONTRACTS 7.4: anybody in the room can send these.
func _forged_packets_do_not_reach_the_decoder() -> void:
	_probe.forge.rpc_id(_net.peer_at(1))
	await _wait(0.5)
	_equal(_probe.voice_of(1)._speaker.opus_sample_rate, 48000, "a forged sentence does not set up the decoder")


## Anybody in the room can also send these inside a sentence that did start well.
func _sounds_that_opus_cannot_read_end_only_that_sentence() -> void:
	_probe.speak.rpc_id(_net.peer_at(1), true)
	_probe.speak.rpc_id(_net.peer_at(2), true)
	await _hears(1, [0, 2], "one friend talks")
	var log: ComplaintCounter = ComplaintCounter.new()
	OS.add_logger(log)
	_probe.garble.rpc_id(_net.peer_at(1), true)
	await _wait(2.0)  # a hundred sounds
	OS.remove_logger(log)
	_equal([log.count <= 1, _probe.listeners(1).has(0), _probe.listeners(2).has(0)], [true, false, true],
			"garbage ends that voice, writes at most once and leaves the other one")
	_probe.garble.rpc_id(_net.peer_at(1), false)
	_probe.speak.rpc_id(_net.peer_at(1), false)
	await _wait(1.0)
	_probe.speak.rpc_id(_net.peer_at(1), true)
	await _hears(1, [0, 2], "the next sentence of that friend is heard again")
	_probe.speak.rpc_id(_net.peer_at(1), false)
	_probe.speak.rpc_id(_net.peer_at(2), false)


## Errors and warnings that this game writes to its log.
class ComplaintCounter extends Logger:
	var count: int = 0

	func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String,
			_editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		count += 1
