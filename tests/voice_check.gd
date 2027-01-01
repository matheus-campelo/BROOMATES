extends VoiceGamesCheck # seconds: 65 # green: ^VOICE SUMMARY: [1-9][0-9]* passed, 0 failed
## Issue 100: after choosing push-to-talk by gamepad, name its button, not the keyboard key.
## Players talk in real games on this computer: this process hosts, one guest is
## there from the start and another arrives in the middle of a sentence.
## Intent: docs/PROGRESS.md M1.5 (heard by distance, cut in the abyss, push-to-talk,
## mute, volume of each player, choice of device, hat and beard that shake), the M1
## gate (at most 300 ms from mouth to ear) and CONTRACTS 7.4 (that volume is kept).
## Run: godot --headless --path . --script res://tests/voice_check.gd


func _play() -> void:
	await _open_game(1)
	current_scene.call(&"_depart")
	await _until(func() -> bool: return _probe.in_arena() == [0, 1], ARENA_SEC)
	await _a_voice_fades_with_distance()
	await _who_talks_has_a_name_and_an_arrow()
	await _each_player_has_a_volume()
	await _hat_and_beard_shake_with_the_voice()
	await _a_late_sentence_catches_up()
	await _somebody_arrives_in_the_middle_of_a_sentence()
	await _push_to_talk_from_the_gamepad()
	await _mute_and_abyss_silence_everyone()
	await _a_dead_microphone_says_so()
	await _forged_packets_do_not_reach_the_decoder()
	await _sounds_that_opus_cannot_read_end_only_that_sentence()
	_an_unplugged_device_is_not_forgotten()
	await _end("VOICE")


func _a_voice_fades_with_distance() -> void:
	_probe.wizard().set_physics_process(false)
	_probe.speak.rpc_id(_net.peer_at(1), true)
	var loud: Array[float] = []
	for metres: float in [2.0, 10.0, 25.0, 41.0]:
		_stand_away(metres)
		loud.append(await _heard_db())
	print("dB at 2, 10, 25 and 41 m: ", loud)
	_equal([loud[0] - loud[1] > 6.0, loud[1] - loud[2] > 6.0, loud[2] > SILENT_DB, loud[3] < SILENT_DB],
			[true, true, true, true], "a voice is quieter at 10 m, faint at 25 m and gone at 41 m")
	_stand_away(3.0)


## M2.13: whoever plays without sound reads who talks and where from.
func _who_talks_has_a_name_and_an_arrow() -> void:
	_stand_away(20.0)
	var rig: ThirdPersonCamera = _probe.wizard().get_node(^"CameraRig") as ThirdPersonCamera
	var tag: VoiceTag = current_scene.find_children("*", "VoiceTag", true, false).filter(
			func(one: VoiceTag) -> bool: return not one.adjustable)[0]
	var quarters: Array[int] = []
	for look: int in 2:  # north, away from who talks, and then to the west
		await _wait(0.5)
		quarters.append(posmod(roundi((tag.get_node(^"Row/Way") as WayMark).get_turn() / (PI / 2.0)), 4))
		rig.apply_look_delta(PI / 2.0, 0.0)
	await _until(tag.is_visible_in_tree)
	_equal([tag.is_visible_in_tree(), (tag.get_node(^"Row/Name") as Label).text, quarters], [true, "Aprendiz 2", [2, 3]],
			"the corner names who talks, with an arrow back and then to the left")
	_stand_away(3.0)


func _each_player_has_a_volume() -> void:
	var before: float = await _heard_db()
	_push_key(KEY_ESCAPE)
	_volume_slider().grab_focus()
	for step: int in 10:
		_push_key(KEY_LEFT)
	_equal([_volume_slider().value, await _heard_db() < SILENT_DB], [0.0, true],
			"the slider of a player down to zero silences that player")
	for step: int in 20:
		_push_key(KEY_RIGHT)
	_equal(roundi((await _heard_db() - before) / 6.0), 1, "and up to 200% makes them twice as loud")
	_push_key(KEY_ESCAPE)
	_probe.close_game.rpc_id(_net.peer_at(1))
	await _until(func() -> bool: return _net.peer_at(1) == 0)
	await _open_game(1)
	await _until(func() -> bool: return _probe.in_arena() == [0, 1], ARENA_SEC)
	_equal(_probe.voice_of(1).volume, 2.0, "who comes back in a new game is as loud as the player chose")
	_probe.voice_of(1).volume = 1.0
	_probe.speak.rpc_id(_net.peer_at(1), true)
	_stand_away(3.0)


func _hat_and_beard_shake_with_the_voice() -> void:
	var bones: Array[StringName] = [&"BeardBone", &"HatBone"]
	var talking: Array = await _travel_deg(bones)
	_probe.speak.rpc_id(_net.peer_at(1), false)
	await _until(func() -> bool: return _probe.listeners(1).is_empty())
	await _wait(0.5)
	var silent: Array = await _travel_deg(bones)
	print("degrees the beard and the hat turned: talking ", talking, " silent ", silent)
	_equal(range(2).map(func(bone: int) -> bool: return talking[bone] > silent[bone] * 3.0),
			[true, true], "beard and hat of who talks shake, and stop with the voice")


func _a_late_sentence_catches_up() -> void:
	_probe.speak.rpc_id(_net.peer_at(1), true)
	root.multiplayer.poll()  # sends it before this game stops for half a second
	OS.delay_msec(500)
	await _until(func() -> bool: return _probe.listeners(1) == [0])
	await _wait(0.5)
	var late: float = _kept_sec()
	var behind: float = _sound_behind_sec()
	# What the game alone keeps waiting, as on a sound card, which a busy computer does not slow.
	var kept: Callable = func() -> float: return _kept_sec() - (_sound_behind_sec() - behind)
	await _until(func() -> bool: return kept.call() < 0.2)
	var caught_up: float = kept.call()
	print("sound waiting to be heard: ", late, " then ", caught_up, ", sound clock behind by ", _sound_behind_sec() - behind)
	_equal([late > 0.3, caught_up < 0.2], [true, true], "a sentence that started late catches up while it is said")


func _somebody_arrives_in_the_middle_of_a_sentence() -> void:
	await _open_game(2)
	await _until(func() -> bool: return _probe.listeners(1) == [0, 2])
	_equal(_probe.listeners(1), [0, 2], "who arrives in the middle of a sentence hears it from there on")
	_probe.speak.rpc_id(_net.peer_at(1), false)
	await _until(func() -> bool: return _probe.listeners(1).is_empty())


func _push_to_talk_from_the_gamepad() -> void:
	_probe.speak(true)
	await _until(func() -> bool: return _probe.listeners(0) == [1, 2])
	_equal(_probe.listeners(0), [1, 2], "with the microphone open it is enough to speak")
	_push_pad(JOY_BUTTON_START)
	_push_pad(JOY_BUTTON_DPAD_RIGHT)
	_push_pad(JOY_BUTTON_A)
	_push_pad(JOY_BUTTON_DPAD_LEFT)  # on the way back it is also the mute button
	_push_pad(JOY_BUTTON_B)
	await _until(func() -> bool: return _probe.listeners(0).is_empty())
	_equal([_chip(), VoiceSettings.new().push_to_talk], ["Segure [↓] para falar", true],
			"the gamepad chooses to hold a button to talk, and the next match remembers it")
	_equal(_probe.listeners(0), [], "then speaking alone reaches nobody")
	for hold: Callable in [func(down: bool) -> void: press_key(KEY_T, down),
			func(down: bool) -> void: press_pad(JOY_BUTTON_DPAD_DOWN, down)]:
		hold.call(true)
		await _until(func() -> bool: return _probe.listeners(0) == [1, 2])
		_equal(_probe.listeners(0), [1, 2], "holding the button does")
		hold.call(false)
		await _until(func() -> bool: return _probe.listeners(0).is_empty())
		_equal(_probe.listeners(0), [], "until it is let go")


func _mute_and_abyss_silence_everyone() -> void:
	_probe.room().microphone.push_to_talk = false
	await _until(func() -> bool: return _probe.listeners(0) == [1, 2])
	_push_key(KEY_N)
	await _until(func() -> bool: return _probe.listeners(0).is_empty())
	_equal([_probe.listeners(0), _chip()], [[], "Mudo"], "mute reaches every listener and the player sees it")
	_push_pad(JOY_BUTTON_DPAD_LEFT)
	await _until(func() -> bool: return _probe.listeners(0) == [1, 2])
	_equal(_probe.listeners(0), [1, 2], "and the gamepad undoes it")
	_probe.wizard().global_position.y = -2.0
	await _until(func() -> bool: return _probe.listeners(0).is_empty())
	_equal(_probe.listeners(0), [], "a wizard that falls into the abyss is cut off")
	_probe.wizard().global_position.y = 1.0
	await _until(func() -> bool: return _probe.listeners(0) == [1, 2])
	_equal(_probe.listeners(0), [1, 2], "and is heard again when it is back")
	await _fly_below_the_ground()
	_equal(_probe.listeners(0), [1, 2], "low on the broom nobody is falling, so everyone still hears it")


func _fly_below_the_ground() -> void:
	var broom: Broom = current_scene.get_node(^"Broom") as Broom
	_probe.wizard().global_position = broom.global_position + Vector3(1.8, 0.0, 0.0)
	_probe.wizard().set_physics_process(true)
	press_key(KEY_E, true)
	await _until(_probe.wizard().is_seated)
	press_key(KEY_E, false)
	broom.global_position.y = -3.0
	await _wait(1.0)


func _a_dead_microphone_says_so() -> void:
	_probe.spoken.plugged = false
	await _until(func() -> bool: return _chip() == "Sem microfone")
	_push_key(KEY_ESCAPE)
	var help: Control = _panel().get_node(^"%Help")
	await process_frame
	await process_frame
	_equal([_chip(), help.is_visible_in_tree()], ["Sem microfone", true],
			"a microphone that dies in the middle of a sentence is reported, with what to do")
	_probe.spoken.plugged = true
	await _until(func() -> bool: return _probe.listeners(0) == [1, 2])
	_equal([_probe.listeners(0), help.visible], [[1, 2], false], "and is heard as soon as it is back")
	_push_key(KEY_ESCAPE)
	_probe.speak(false)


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


func _an_unplugged_device_is_not_forgotten() -> void:
	var chosen: VoiceSettings = VoiceSettings.new()
	chosen.input_device = "Headset"
	chosen.save()
	var next_match: VoiceSettings = VoiceSettings.new()
	_equal([VoiceSettings.plugged_in(next_match.input_device, ["Default", "Headset"]),
			VoiceSettings.plugged_in(next_match.input_device, ["Default"])], ["Headset", "Default"],
			"the chosen microphone comes back when it is plugged in, and until then the system's is used")


func _stand_away(metres: float) -> void:
	_probe.wizard().global_position = (_probe.remote(1).global_position
			+ Vector3(0.0, 1.0, -metres))


## How much each bone of the guest's wizard turned in a second, back and forth, as
## it is drawn here.
func _travel_deg(bones: Array[StringName]) -> Array:
	var skeleton: Skeleton3D = (_probe.remote(1).get_node(^"VisualRoot") as WizardVisual).get_skeleton()
	var poses: Array = bones.map(func(_bone: StringName) -> Array: return [])
	var note: Callable = func() -> void:
		for bone: int in bones.size():
			poses[bone].append(skeleton.get_bone_pose_rotation(skeleton.find_bone(bones[bone])))
	skeleton.skeleton_updated.connect(note)
	await _wait(1.0)
	skeleton.skeleton_updated.disconnect(note)
	return poses.map(func(turns: Array) -> float:
		return range(1, turns.size()).reduce(func(sum: float, at: int) -> float:
			return sum + rad_to_deg(turns[at - 1].angle_to(turns[at])), 0.0))


## Seconds of the guest's voice that arrived and were not played yet.
func _kept_sec() -> float:
	var playback: AudioStreamPlaybackOpus = _probe.voice_of(1)._speaker.audio_stream_playback_opus
	return playback.queue_length_frames() / float(VoiceMicrophone.SAMPLE_RATE) if playback != null else 0.0


## Seconds between the clock of this computer and that of the sound in this sentence. Headless,
## Godot rests for a whole buffer after each mix, however long the mix took: on a busy computer
## its sound was measured 5% slow, and all that it did not play stays in the queue.
func _sound_behind_sec() -> float:
	var playback: AudioStreamPlaybackOpus = _probe.voice_of(1)._speaker.audio_stream_playback_opus
	if playback == null:
		return 0.0
	AudioServer.lock()  # a mix between the two readings would count as sound not played
	var played: float = playback.get_playback_position() + AudioServer.get_time_since_last_mix()
	AudioServer.unlock()
	return Time.get_ticks_usec() / 1_000_000.0 - played


## Errors and warnings that this game writes to its log.
class ComplaintCounter extends Logger:
	var count: int = 0

	func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String,
			_editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		count += 1
