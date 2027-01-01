class_name SoundRelease
extends RefCounted
## Ends the sounds of a test run before its SceneTree quits. The game closes its sounds
## first (AudioManager); a test run quits on its own, and Godot lets go of a sound some
## frames after it stops, so the ones still playing are waited for.

const RELEASE_FRAMES: int = 300


func run(tree: SceneTree) -> void:
	tree.paused = true  # or the music bed would start again
	var ending: Array[WeakRef] = []
	for player: Node in _players(tree):
		if player.call(&"has_stream_playback"):
			ending.append(weakref(player.call(&"get_stream_playback")))
			player.call(&"stop")
	for _frame: int in RELEASE_FRAMES:
		if ending.all(func(sound: WeakRef) -> bool: return sound.get_ref() == null):
			return
		await tree.process_frame


func _players(tree: SceneTree) -> Array[Node]:
	var found: Array[Node] = []
	for kind: String in ["AudioStreamPlayer", "AudioStreamPlayer3D"]:
		found.append_array(tree.root.find_children("*", kind, true, false))
	return found
