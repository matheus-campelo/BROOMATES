extends VoiceGamesCheck # green: ^VOICE PLACES SUMMARY: [1-9][0-9]* passed, 0 failed
## What this game does with a friend's voice for where the friend is. This process hosts one
## guest, a real game on this computer.
## Intent: docs/PROGRESS.md M4.7a (the echo of the place of who talks, and what was on its
## way cut at the abyss) and issue 86 (a voice is muffled through a closed door).
## Run: godot --headless --path . --script res://tests/voice_places_check.gd


func _play() -> void:
	await _open_game(1)
	current_scene.call(&"_depart")
	await _until(func() -> bool: return _probe.in_arena() == [0, 1], ARENA_SEC)
	await _a_friend_is_heard_from_where_they_are()
	await _a_shut_door_muffles_a_friend()
	await _end("VOICE PLACES")


## The friend walks into a cold room and then falls: what this game does with their voice.
func _a_friend_is_heard_from_where_they_are() -> void:
	var voice: WizardVoice = _probe.voice_of(1)
	var home: Vector3 = _probe.remote(1).global_position
	var room: AcousticZone = (load("res://scenes/world/acoustic_zone.tscn") as PackedScene).instantiate()
	room.place = AcousticZone.Place.COLD_ROOM
	room.position = home
	current_scene.add_child(room)
	await _until(func() -> bool: return voice.bus == &"VoiceCold")
	_equal([voice.bus, voice.cut], [&"VoiceCold", false], "in a cold room a friend has its echo")
	room.free()
	await _until(func() -> bool: return voice.bus == &"Voice")
	_equal(voice.bus, &"Voice", "and none once out")
	_probe.stand_at.rpc_id(_net.peer_at(1), Vector3(home.x, -2.0, home.z))
	await _until(func() -> bool: return voice.cut)
	_equal([voice.cut, voice.volume_db < -70.0], [true, true], "a friend that falls into the abyss is cut short")
	_probe.stand_at.rpc_id(_net.peer_at(1), home)
	await _until(func() -> bool: return not voice.cut)
	_equal([voice.cut, voice.volume_db > -70.0], [false, true], "and comes back with them")


## The friend in the manager's office and this player outside, beside the door, where a
## straight line between the two goes through the wall. Outside is the -Z of the door.
func _a_shut_door_muffles_a_friend() -> void:
	var voice: WizardVoice = _probe.voice_of(1)
	var door: WeightPlateDoor = current_scene.get_node(^"PuzzleSync/WeightPlateDoor") as WeightPlateDoor
	var outside: Vector3 = door.to_global(Vector3(3.0, 0.1, -2.5))
	_probe.wizard().global_position = outside
	_put_the_friend(door.to_global(Vector3(2.0, 0.1, 4.0)))
	await _until(func() -> bool: return voice.bus == &"VoiceMuffled")
	_equal([voice.bus, voice.cut], [&"VoiceMuffled", false], "a friend behind a shut door is muffled")
	_probe.wizard().global_position = door.to_global(Vector3(-2.0, 0.1, 4.0))
	await _until(func() -> bool: return voice.bus == &"VoiceOffice")
	_equal(voice.bus, &"VoiceOffice", "and not for who is shut in with them")
	_probe.wizard().global_position = outside
	await _until(func() -> bool: return voice.bus == &"VoiceMuffled")
	_put_the_friend(door.to_global(Vector3(0.0, 0.15, 1.95)))
	await _until(func() -> bool: return voice.bus == &"VoiceOffice")
	_equal([voice.bus, door.is_open()], [&"VoiceOffice", false],
			"the plate inside opens the door, and the voice is clear before the leaf is all the way up")


## By the host, who takes nobody's own word for more than 12 m at once.
func _put_the_friend(there: Vector3) -> void:
	(current_scene.get_node(^"GreyboxArena") as GreyboxArena).place(
			_probe.remote(1), there, BodySnapshot.Move.LAID_OUT)
