extends GamesCheck
## A friend talks to a wizard with open speakers, in two real games on this computer:
## this process hosts and has the speakers.
## Intent: docs/PROGRESS.md M2.20 (with open speakers a friend's voice does not go
## back to them) and docs/CONTRACTS.md 7.4 (the echo cut keeps up with the speakers).
## Run: godot --headless --path . --script res://tests/voice_echo_check.gd

const LISTEN_SEC: float = 5.0

var _probe: VoiceProbe = VoiceProbe.new()


func _add_probe() -> void:
	# Or the choices of whoever runs it would change what is measured.
	VoiceSettings.file_path = "user://voice_echo_check_%d.cfg" % OS.get_process_id()
	_probe.name = &"Probe"
	root.add_child(_probe)


func _play() -> void:
	await _open_game(1)
	current_scene.call(&"_depart")
	await _until(func() -> bool: return _probe.spoken != null and _probe._heard.size() == 2)
	_probe.spoken.open_speakers()
	await _a_friend_does_not_come_back()
	await _who_has_open_speakers_is_heard()
	await _the_cut_keeps_up_with_the_speakers()
	await _close_room()
	_finish("VOICE ECHO")


func _a_friend_does_not_come_back() -> void:
	_probe.speak.rpc_id(_net.peer_at(1), true)
	await _until(func() -> bool: return _probe.listeners(1) == [0])
	await _wait(5.0)  # the cut learns the room from the first words
	var microphone: VoiceMicrophone = _probe.room().microphone
	var ticks: int = int(LISTEN_SEC * Engine.physics_ticks_per_second)
	var back: int = 0
	for tick: int in ticks:
		await physics_frame
		back += int(microphone.is_talking() and microphone.level() > VoiceProbe.AUDIBLE)
	var share: float = float(back) / ticks
	print("share of the time the friend hears themselves: ", share)
	_equal([_probe.listeners(1), share < 0.5], [[0], true],
			"a friend's voice arrives, and the open speakers do not send it back")
	_probe.speak.rpc_id(_net.peer_at(1), false)
	await _until(func() -> bool: return _probe.listeners(1).is_empty())


func _who_has_open_speakers_is_heard() -> void:
	_probe.speak(true)
	await _until(func() -> bool: return _probe.listeners(0) == [1])
	_equal(_probe.listeners(0), [1], "who has open speakers is still heard")
	_probe.speak(false)


func _the_cut_keeps_up_with_the_speakers() -> void:
	_probe.spoken.plugged = false
	await _wait(1.0)  # only the speakers go on
	_probe.spoken.plugged = true
	await _wait(2.5)
	var behind: float = (_probe.room().microphone._mic.mastercapture.get_frames_available()
			/ AudioServer.get_mix_rate())
	print("seconds the cut is behind the speakers: ", behind)
	_equal(behind < 0.3, true, "the echo cut catches up with speakers that got a second ahead")
