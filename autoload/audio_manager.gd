class_name AudioManagerNode
extends Node
## Every sound of the game is played here, from the menu to the arena. The recipes in
## data/audio/sfx_bank.tres become sounds once, when the game opens.
##
## Tree: AudioManager (Node, autoload)
##       |- Voice1..Voice32 (AudioStreamPlayer3D, bus SFX)
##       '- AudioMix (sounds of the screens, ambience and music)
## Each computer plays what it sees happen: sounds never travel through the network.
##
## CI checks each script alone, where autoload names do not exist: reach this node
## with get_node(^"/root/AudioManager"), typed by the class name.

signal sfx_played(sfx_id: StringName)
## A sound of the world that has words for whoever does not hear it. One that comes from
## everywhere is at Vector3.INF.
signal caption_heard(caption: String, at: Vector3)
## Empty when back in the places that have the music of the game.
signal ambience_changed(zone_id: StringName)

const BANK: SfxBankData = preload("res://data/audio/sfx_bank.tres")
## Four wizards thrown off the broom ask for 17 sounds in one frame, and their hats and
## beards bounce while those still ring.
const VOICES: int = 32
## Nothing in the world is heard from further away.
const REACH_M: float = 45.0
const HEADROOM_DB: float = -3.0
const LOUDEST_DB: float = -2.0
const QUIETEST: float = 0.2
const STRONGEST: float = 1.6
## Seeds this far apart give takes of one sound that do not resemble each other.
const TAKE_SEED_GAP: int = 7919
## The longest that the game waits for its sounds to end. They took up to 0.1 s.
const LAST_SOUNDS_SEC: float = 0.5
## Where the music stops (docs/ART_DIRECTION.md section 3).
const SILENT_ZONES: Array[StringName] = [&"cold_storage"]

var _recipes: Dictionary[StringName, SfxRecipeData] = {}
var _streams: Dictionary[StringName, AudioStream] = {}
var _voices: Array[AudioStreamPlayer3D] = []
var _next_voice: int = 0
var _mix: AudioMix = AudioMix.new()
var _mix_levels: Dictionary[StringName, float] = {}


func _ready() -> void:
	var file: ConfigFile = SettingsFile.read()
	for bus: StringName in SettingsFile.BUSES:
		_mix_levels[bus] = AudioServer.get_bus_volume_linear(AudioServer.get_bus_index(bus))
		_set_volume(bus, SettingsFile.volume(file, bus))
	SettingsFile.live.volume_changed.connect(_set_volume)
	for recipe: SfxRecipeData in BANK.recipes:
		_recipes[recipe.id] = recipe
		_streams[recipe.id] = _takes_of(recipe)
	for number: int in VOICES:
		var voice: AudioStreamPlayer3D = _new_voice()
		voice.name = "Voice%d" % (number + 1)
		add_child(voice)
		_voices.append(voice)
	_mix.name = "AudioMix"
	add_child(_mix)
	get_tree().auto_accept_quit = false


## Percent of the authored mix, not a multiplier on the last slider position.
func _set_volume(bus: StringName, percent: int) -> void:
	var index: int = AudioServer.get_bus_index(bus)
	AudioServer.set_bus_mute(index, percent == 0)
	AudioServer.set_bus_volume_linear(index, _mix_levels[bus] * percent / 100.0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_close_game()


## Godot 4.7.2 lets go of a sound some frames after it stops. One that still plays when the
## game ends is left behind, and a friend's voice then outlives two-voip, which mixes it.
func _close_game() -> void:
	get_tree().paused = true  # or something would start another sound
	var ending: Array[WeakRef] = []
	for kind: String in ["AudioStreamPlayer", "AudioStreamPlayer3D"]:
		for player: Node in get_tree().root.find_children("*", kind, true, false):
			if player.call(&"has_stream_playback"):  # `playing` is false in a paused game
				ending.append(weakref(player.call(&"get_stream_playback")))
				player.call(&"stop")
	var limit: SceneTreeTimer = get_tree().create_timer(LAST_SOUNDS_SEC)
	while limit.time_left > 0.0 and ending.any(func(sound: WeakRef) -> bool:
			return sound.get_ref() != null):
		await get_tree().process_frame
	get_tree().quit()


## Plays it at that place in the world. False when the bank has no such sound.
func play_at(sfx_id: StringName, at: Vector3, intensity: float = 1.0,
		pitch: float = 1.0) -> bool:
	if not _has(sfx_id):
		return false
	var voice: AudioStreamPlayer3D = _claim_voice()
	voice.stream = _streams[sfx_id]
	voice.global_position = at
	voice.volume_db = _volume_of(sfx_id, intensity)
	voice.pitch_scale = pitch
	voice.play()
	sfx_played.emit(sfx_id)
	if not _recipes[sfx_id].caption.is_empty():
		caption_heard.emit(_recipes[sfx_id].caption, at)
	return true


## Plays it for whoever is at this computer, coming from nowhere in the world.
func play_ui(sfx_id: StringName, intensity: float = 1.0, pitch: float = 1.0) -> bool:
	if not _has(sfx_id):
		return false
	_mix.play_ui(_streams[sfx_id], _volume_of(sfx_id, intensity), pitch)
	sfx_played.emit(sfx_id)
	return true


## Words from the loudspeakers, which everybody hears wherever they are.
func announce(sfx_id: StringName, words: String) -> void:
	if play_ui(sfx_id):
		caption_heard.emit(words, Vector3.INF)


## A player of its own for a sound that goes along with something or can be cut short.
## It is a silent child of `owner`, who plays it, stops it and takes it along when freed.
func player_on(sfx_id: StringName, owner: Node3D) -> AudioStreamPlayer3D:
	var voice: AudioStreamPlayer3D = _new_voice()
	voice.stream = _streams[sfx_id]
	voice.volume_db = _volume_of(sfx_id, 1.0)
	owner.add_child(voice)
	return voice


## The same for the music, out of something in the world, heard only from this near.
func music_on(owner: Node3D, reach_m: float) -> AudioStreamPlayer3D:
	var voice: AudioStreamPlayer3D = _new_voice()
	voice.bus = &"Music"
	voice.stream = _mix.get_music()
	voice.max_distance = reach_m
	owner.add_child(voice)
	return voice


## From 0, calm, to 1, flying at full speed: the music rises with it.
func set_excitement(value: float) -> void:
	_mix.excitement = value


## From 0, a calm supermarket, to 1, with the Arcane Storm here: the music is as excited as in
## a fast flight but out of tune, and the ambience a hum over it.
func set_storm(value: float) -> void:
	_mix.storm = value


func set_zone(zone_id: StringName) -> void:
	_mix.has_music = not zone_id in SILENT_ZONES
	ambience_changed.emit(zone_id)


func _has(sfx_id: StringName) -> bool:
	if not _streams.has(sfx_id):
		push_warning("AudioManager: no sound called %s" % sfx_id)
		return false
	return true


func _takes_of(recipe: SfxRecipeData) -> AudioStreamRandomizer:
	var takes: AudioStreamRandomizer = AudioStreamRandomizer.new()
	takes.random_pitch = 1.0 + recipe.pitch_jitter
	for stream: AudioStream in recipe.streams:
		if stream is AudioStreamOggVorbis:
			(stream as AudioStreamOggVorbis).loop = recipe.loop
		takes.add_stream(-1, stream)
	if recipe.streams.is_empty():
		for take: int in recipe.takes:
			takes.add_stream(-1, SfxSynth.render(recipe,
					(hash(recipe.id) & 0xFFFF) + take * TAKE_SEED_GAP))
	return takes


func _new_voice() -> AudioStreamPlayer3D:
	var voice: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	voice.bus = &"SFX"
	voice.area_mask = AcousticZone.LAYER
	voice.unit_size = 4.0
	voice.max_distance = REACH_M
	voice.max_db = 0.0
	return voice


func _volume_of(sfx_id: StringName, intensity: float) -> float:
	var asked_db: float = linear_to_db(clampf(intensity, QUIETEST, STRONGEST))
	return minf(_recipes[sfx_id].volume_db + HEADROOM_DB + asked_db, LOUDEST_DB)


## The next free one, or the one that started longest ago when all of them are busy.
func _claim_voice() -> AudioStreamPlayer3D:
	var chosen: int = _next_voice
	for offset: int in VOICES:
		var index: int = (_next_voice + offset) % VOICES
		if not _voices[index].playing:
			chosen = index
			break
	_next_voice = (chosen + 1) % VOICES
	return _voices[chosen]
