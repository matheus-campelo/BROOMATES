extends VoiceGamesCheck # seconds: 43 # green: ^VOICE ECHO SUMMARY: [1-9][0-9]* passed, 0 failed
## A friend talks to a wizard with open speakers, in two real games on this computer:
## this process hosts and has the speakers.
## Intent: docs/PROGRESS.md M2.20 (with open speakers a friend's voice does not go
## back to them) and docs/CONTRACTS.md 7.4 (the echo cut keeps up with the speakers and
## leaves the player's own words whole).
## Run: godot --headless --path . --script res://tests/voice_echo_check.gd

const LISTEN_SEC: float = 5.0
## With silent speakers the measure itself reaches 20 ms.
const MAX_LOST_MSEC: int = 20


func _play() -> void:
	await _the_cut_spares_the_player()  # alone, because it stops this game for seconds
	await _open_game(1)
	current_scene.call(&"_depart")
	await _until(func() -> bool: return _probe.in_arena() == [0, 1], ARENA_SEC)
	_probe.spoken.open_speakers()
	await _a_friend_does_not_come_back()
	await _who_has_open_speakers_is_heard()
	await _the_cut_keeps_up_with_the_speakers()
	await _end("VOICE ECHO")


## Before their first sentence. The sound is the lobby's own, as if from one side in the
## second case, and long enough in the third for the cut to start over.
func _the_cut_spares_the_player() -> void:
	var lobby: PackedVector2Array = await _what_plays(&"Master", 1.0)
	var beside: PackedVector2Array = Transform2D(Vector2.RIGHT, Vector2.DOWN * 0.5, Vector2.ZERO) * lobby
	var sentence: Array[PackedVector2Array] = _probe.spoken.sentence()
	var lost: Array[int] = []
	for before: Array in [[lobby, 5.0], [beside, 5.0], [lobby, 305.0]]:
		var trial: EchoCutTrial = EchoCutTrial.new(_probe.room().microphone)
		trial.listen(before[0], before[1])
		lost.append(trial.lost_msec(sentence, lobby))
	print("ms lost after 5 s of lobby, of a friend on one side, after 5 min of lobby: ", lost)
	_equal(lost.max() <= MAX_LOST_MSEC, true, "the echo cut leaves the player's words whole")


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
