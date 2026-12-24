class_name SpokenVoice
extends Node
## Somebody at the microphone of a game with no sound card, as in the CI: a recorded
## sentence takes the place of AudioServer.get_input_frames, and from there on it goes
## through the real two-voip. Said over and over, it has no pause that would end it.

const SAMPLE: String = "res://tests/voice_sample.wav"
const CHUNK_USEC: int = VoiceMicrophone.FRAME_MSEC * 1000

var speaking: bool = false
var plugged: bool = true

var _microphone: VoiceMicrophone
var _speech: PackedByteArray = []
var _begun_usec: int = Time.get_ticks_usec()
var _chunks: int = 0


func _init(microphone: VoiceMicrophone) -> void:
	_microphone = microphone
	_speech = AudioStreamWAV.load_from_file(SAMPLE).data
	process_priority = -1  # before two-voip looks for a gap in the sound


func _process(_delta: float) -> void:
	_microphone._is_open = true  # the real device never opens here
	while _begun_usec + (_chunks + 1) * CHUNK_USEC <= Time.get_ticks_usec():
		if plugged:
			_hand_over(_begun_usec + _chunks * CHUNK_USEC)
		_chunks += 1


## What TwoVoipMic._process does with each 20 ms it reads from the device.
func _hand_over(first_frame_usec: int) -> void:
	var mic: VoiceMicrophone.TwoVoipMic = _microphone._mic
	var raw: PackedVector2Array = []
	raw.resize(mic.audio_chunk_size)
	if speaking:
		for frame: int in raw.size():
			# The recording has half the samples per second of the device.
			var sample: int = (_chunks * raw.size() + frame) / 2 * 2 % _speech.size()
			raw[frame] = Vector2.ONE * _speech.decode_s16(sample) / 32768.0
	var chunk: PackedVector2Array = mic.conditioner.condition(raw, PackedVector2Array())
	mic.predicted_first_frame_time = first_frame_usec
	mic.store_conditioned_chunk(chunk, first_frame_usec)
	mic.processvox(mic.conditioner.get_rms() if mic.rootmeansquaremaxmeasurement
			else mic.conditioner.get_peak(), 0.0, chunk)
	if mic.currentlytalking:
		mic.processopuschunk(0)
