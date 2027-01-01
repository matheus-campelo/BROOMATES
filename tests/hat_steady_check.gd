extends SceneTree # seconds: 28 # green: ^HAT STEADY SUMMARY: [1-9][0-9]* passed, 0 failed
## The hat and the beard of a wizard standing in the match hold still while nobody speaks
## into the open microphone, from the moment it opens and with somebody typing beside it
## (issue 77). They shake when the player speaks, quietly too (GDD 3.6).
## The recordings go through the real two-voip at the pace of a voice.
## Run: godot --headless --path . --script res://tests/hat_steady_check.gd

const WORLD: String = "res://scenes/main/online_world.tscn"
const TYPING: String = "res://tests/room_typing.wav"
## A keyboard on the desk of the microphone: 5 dB below the loudest that stays quiet.
const TYPING_DB: float = -50.0
const QUIET_SPEECH_DB: float = -50.0
const SPEECH_DB: float = -25.0
const FPS: int = 120
## The wizard has landed and its springs have settled.
const LANDING_SEC: float = 3.0
const TYPING_SEC: float = 10.0
const SPEECH_SEC: float = 4.0
## What is slower than this is the sway of a wizard that breathes, and is wanted.
const SWAY_SEC: float = 1.0 / 6.0
const STILL_DEG: float = 0.3
const SHAKE_DEG: float = 1.0

var _passed: int = 0
var _failures: int = 0
var _microphone: VoiceMicrophone
## Of what the microphone sent to the friends (RMS).
var _loudest: float = 0.0
var _bones: Array[int] = []
var _turns: Array[PackedFloat32Array] = [[], []]


## A room, or a player, at a loudness (dBFS, RMS of the whole recording).
class Sound extends SpokenVoice:
	func _ready() -> void:
		speaking = true  # a microphone just opened: its automatic gain has heard nobody

	func hear(path: String, db: float) -> void:
		_speech = AudioStreamWAV.load_from_file(path).data
		var energy: float = 0.0
		for at: int in range(0, _speech.size(), 2):
			energy += pow(_speech.decode_s16(at) / 32768.0, 2.0)
		var gain: float = db_to_linear(db) / sqrt(energy / (_speech.size() / 2.0))
		for at: int in range(0, _speech.size(), 2):
			_speech.encode_s16(at, clampi(roundi(_speech.decode_s16(at) * gain), -32768, 32767))


## Last on the skeleton: it sees the pose that is drawn.
class Witness extends SkeletonModifier3D:
	signal posed
	func _process_modification() -> void:
		posed.emit()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	SettingsFile.path = "user://hat_steady_check.cfg"
	Engine.max_fps = FPS
	(root.get_node(^"NetworkManager") as NetworkManagerNode).start_local_training()
	change_scene_to_file(WORLD)
	while current_scene == null or current_scene.scene_file_path != WORLD:
		await process_frame
	var visual: WizardVisual = current_scene.get_node(^"WizardPlayer/VisualRoot") as WizardVisual
	var skeleton: Skeleton3D = visual.get_skeleton()
	_bones = [skeleton.find_bone("HatBone"), skeleton.find_bone("BeardBone")]
	var witness: Witness = Witness.new()
	witness.posed.connect(_note.bind(skeleton))
	skeleton.add_child(witness)
	await create_timer(LANDING_SEC).timeout

	_microphone = (root.get_node(^"Voice") as ProximityVoice).microphone
	var sound: Sound = Sound.new(_microphone)
	sound.hear(TYPING, TYPING_DB)
	_microphone.add_child(sound)
	var typing: Array[float] = await _shake_deg(TYPING_SEC)
	_expect(_loudest > 0.0, "the typing opens the voice gate, or its silence would prove nothing")
	_expect(typing[0] < STILL_DEG, "somebody types beside the microphone: the hat is still, %.2f deg" % typing[0])
	_expect(typing[1] < STILL_DEG, "somebody types beside the microphone: the beard is still, %.2f deg" % typing[1])
	for db: float in [QUIET_SPEECH_DB, SPEECH_DB]:
		sound.hear(SpokenVoice.SAMPLE, db)
		var speech: Array[float] = await _shake_deg(SPEECH_SEC)
		_expect(speech[0] > SHAKE_DEG, "the player speaks at %d dBFS: the hat shakes, %.2f deg" % [db, speech[0]])
		_expect(speech[1] > SHAKE_DEG, "the player speaks at %d dBFS: the beard shakes, %.2f deg" % [db, speech[1]])
	print("HAT STEADY SUMMARY: %d passed, %d failed" % [_passed, _failures])
	quit(1 if _failures > 0 else 0)


func _note(skeleton: Skeleton3D) -> void:
	if _microphone != null:
		_loudest = maxf(_loudest, _microphone.sent_level())
	for at: int in 2:
		var rest: Quaternion = skeleton.get_bone_rest(_bones[at]).basis.get_rotation_quaternion()
		var turn: Quaternion = rest.inverse() * skeleton.get_bone_pose_rotation(_bones[at])
		_turns[at].append(rad_to_deg(2.0 * atan2(turn.x, turn.w)))


## From one end to the other, without the slow sway: of the hat and of the beard.
func _shake_deg(seconds: float) -> Array[float]:
	_turns = [[], []]
	await create_timer(seconds).timeout
	var shakes: Array[float] = []
	print("frames per second: ", _turns[0].size() / seconds)
	for turns: PackedFloat32Array in _turns:
		var half: int = roundi(SWAY_SEC * turns.size() / seconds / 2.0)
		var fast: PackedFloat32Array = []
		for at: int in range(half, turns.size() - half):
			var sway: float = 0.0
			for near: int in range(at - half, at + half + 1):
				sway += turns[near] / (2 * half + 1)
			fast.append(turns[at] - sway)
		fast.sort()
		shakes.append(fast[-1] - fast[0])
	return shakes


func _expect(is_right: bool, what: String) -> void:
	if is_right:
		_passed += 1
	else:
		_failures += 1
	print(("PASS: " if is_right else "FAIL: ") + what)
