class_name WizardVoice
extends AudioStreamPlayer3D
## The voice of another player, heard from where sound_from says.
##
## Tree: WizardVoice (AudioStreamPlayer3D, bus Voice or one that AcousticZone names)
##       '- TwoVoipSpeaker (two_voip_speaker.tscn)

## Sound keeps coming, but the packet that opens the sentence never did.
signal start_missing

const VoiceSpeaker = preload("res://scenes/voice/voice_speaker.gd")
const FRAME_SIZE: int = VoiceMicrophone.SAMPLE_RATE * VoiceMicrophone.FRAME_MSEC / 1000
## Twenty times a normal packet: anything longer is not a voice.
const MAX_PACKET_BYTES: int = 1000
const CONTROLS_REMEMBERED: int = 8
## Nothing of a voice that is cut comes through.
const CUT_DB: float = -80.0
## Loudest a voice gets close by, at volume 1.
const CLOSE_DB: float = 3.0
const HEADLESS_LIMIT: int = 10
const LOUDNESS_FRAMES: int = 256
## Sounds (1 s) that show how early the network delivers.
const PACE_SOUNDS: int = 50
## How early a sound has to arrive to be safe from a slow frame of the game.
const EARLY_SAMPLES: int = VoiceMicrophone.SAMPLE_RATE * 60 / 1000

## NetworkManager.slot_of its player, who is known by the colour and the number of it.
var slot: int = 0
## NetworkManager.person_of its player.
var person: String
## 1 is as sent, 2 is the loudest, 0 is silent.
var volume: float = 1.0: set = set_volume
## Its wizard is falling into the abyss. What was still on the way is not heard either.
var cut: bool = false: set = set_cut

var _controls: Array[PackedByteArray] = []
var _headless_sounds: int = 0
## RMS of each 20 ms frame, by frame number, until it is played.
var _loudness: PackedFloat32Array = []
var _earliness: PackedInt32Array = []

@onready var _speaker: VoiceSpeaker = $TwoVoipSpeaker


func _init() -> void:
	_loudness.resize(LOUDNESS_FRAMES)


func set_volume(ratio: float) -> void:
	volume = clampf(ratio, 0.0, 2.0)
	_apply_volume()


func set_cut(is_cut: bool) -> void:
	cut = is_cut
	_apply_volume()


## Godot ramps a new volume over one buffer of the mix, so a cut does not click.
func _apply_volume() -> void:
	volume_db = CUT_DB if cut else linear_to_db(volume)
	max_db = CLOSE_DB + volume_db  # or a close voice would not change


## Godot listens from the camera. The voice comes from the way of a place that is seen
## through it, but as far as `metres`.
func sound_from(ears: Camera3D, place: Vector3, metres: float) -> void:
	var from: Vector3 = ears.global_position
	global_position = from + from.direction_to(place) * metres


func receive(packet: PackedByteArray) -> void:
	if packet.size() > MAX_PACKET_BYTES:
		return
	if TwoVoipPacket.is_control_packet(packet):
		_receive_control(packet)
		return
	if _speaker.refused:
		return
	_headless_sounds = 0 if _speaker.inopusstream else _headless_sounds + 1
	if _headless_sounds == HEADLESS_LIMIT:
		_headless_sounds = 0
		start_missing.emit()
	_keep_pace(packet)
	_play(packet)


func is_talking() -> bool:
	return _speaker.inopusstream


## Loudness (RMS) of the 20 ms being heard now.
func level() -> float:
	var playback: AudioStreamPlaybackOpus = _speaker.audio_stream_playback_opus
	if playback == null or not playback.is_playing():
		return 0.0
	return _loudness[posmod(floori(_sample_heard() / float(FRAME_SIZE)), LOUDNESS_FRAMES)]


func _sample_heard() -> int:
	return (int(_speaker.playbackstartframenumber)
			+ _speaker.audio_stream_playback_opus.get_frame_number_actually_in_speaker())


## The start of a sentence comes several times, and playing it again would cut it.
func _receive_control(packet: PackedByteArray) -> void:
	var fields: Array = TwoVoipPacket.decode_control_packet(packet)
	if _controls.has(packet) or not _is_from_this_game(fields):
		return
	_controls.append(packet)
	if _controls.size() > CONTROLS_REMEMBERED:
		_controls.pop_front()
	if fields[0] == TwoVoipPacket.TYPE_START:
		# two-voip would time every sentence by the first one ever heard, and one
		# late packet while the arena loads would delay this player for good.
		_speaker.source_clock_offset_bound_valid = false
		_speaker.playout_timeline_base_offset_valid = false
		_speaker.refused = false
	_play(packet)


func _play(packet: PackedByteArray) -> void:
	var played: int = _speaker.tailframenumber
	var squares: float = _speaker.outputsumsquares
	_speaker.receive_audio_packet(packet)
	var fresh: int = _speaker.tailframenumber - played
	if fresh <= 0 or _speaker.outputsumsquares < squares:
		return
	var rms: float = sqrt((_speaker.outputsumsquares - squares) / fresh)
	for frame: int in range(played / FRAME_SIZE, _speaker.tailframenumber / FRAME_SIZE):
		_loudness[frame % LOUDNESS_FRAMES] = rms


## A sentence that starts late would stay late to its end. When everything in the
## last second came earlier than it had to, the rest plays a little faster.
func _keep_pace(packet: PackedByteArray) -> void:
	var sound: TwoVoipPacket.ReceivedPacket = TwoVoipPacket.ReceivedPacket.new(packet)
	var playback: AudioStreamPlaybackOpus = _speaker.audio_stream_playback_opus
	if (playback == null or not _speaker.inopusstream
			or not sound.resolve_audio(false, _speaker.lenchunkprefix,
					_speaker.opusstreamcount, _speaker.opusframecount)):
		_earliness.clear()
		return
	_earliness.append(sound.frame_count * FRAME_SIZE - _sample_heard())
	if _earliness.size() < PACE_SOUNDS:
		return
	_earliness.sort()
	var spare: int = (_earliness[0] - EARLY_SAMPLES
			- playback.get_playout_recovery_remaining_frames())
	_earliness.clear()
	if spare > 0:
		# two-voip raises its own target after a pause, and would then not hurry.
		playback.configure_playout_recovery(
				EARLY_SAMPLES, _speaker.maximum_playout_recovery_speed)
		playback.request_playout_recovery(spare)


## The decoder trusts what these packets say, and anybody in the room can send one.
static func _is_from_this_game(fields: Array) -> bool:
	const Header = TwoVoipPacket.HeaderField
	for field: int in fields.size():
		var is_word: bool = field == Header.TYPE or field == Header.AUDIO_ENCODING
		if typeof(fields[field]) != (TYPE_STRING if is_word else TYPE_FLOAT):
			return false
	if not TwoVoipPacket.header_is_valid(fields):
		return TwoVoipPacket.mid_is_valid(fields) or TwoVoipPacket.footer_is_valid(fields)
	return (fields[Header.AUDIO_ENCODING] == TwoVoipPacket.ENCODING_BINARY
			and fields[Header.OPUS_SAMPLE_RATE] == VoiceMicrophone.SAMPLE_RATE
			and fields[Header.OPUS_CHANNELS] == VoiceMicrophone.CHANNELS
			and fields[Header.OPUS_FRAME_SIZE] == FRAME_SIZE
			and fields[Header.CHUNK_PREFIX_LENGTH] == TwoVoipPacket.CHUNK_SEQUENCE_PREFIX_SIZE)
