class_name EchoCutTrial
extends RefCounted
## A new echo cut of the game, with headphones: how much of what the player says it takes
## away, against the same filters without it. Sound goes in as fast as it can.

## Quieter than this (RMS) is a pause of the sentence.
const SPEECH: float = 0.03

var _microphone: VoiceMicrophone
var _uncut: TwoVoipWebRTCConditioner = TwoVoipWebRTCConditioner.new()
var _chunks: int = 0


func _init(microphone: VoiceMicrophone) -> void:
	_microphone = microphone
	_microphone._configure()
	var mic: VoiceMicrophone.TwoVoipMic = _microphone._mic
	_uncut.initialize(VoiceMicrophone.FRAME_MSEC, mic.input_mix_rate, VoiceMicrophone.SAMPLE_RATE,
			VoiceMicrophone.CHANNELS)
	_uncut.set_denoising_level(mic.denoiser_mode)
	_uncut.set_agc_enabled(mic.agc_enabled)


## Nobody talks, and the speakers play this over and over.
func listen(speakers: PackedVector2Array, sec: float) -> void:
	var silence: PackedVector2Array = []
	silence.resize(_microphone._mic.audio_chunk_size)
	for chunk: int in int(sec * 1000.0 / VoiceMicrophone.FRAME_MSEC):
		_hear(silence, speakers)


func lost_msec(sentence: Array[PackedVector2Array], speakers: PackedVector2Array) -> int:
	var lost: int = 0
	for raw: PackedVector2Array in sentence:
		_hear(raw, speakers)
		var said: float = _uncut.get_rms()
		if said > SPEECH and _microphone._mic.conditioner.get_rms() < said * 0.1:
			lost += VoiceMicrophone.FRAME_MSEC
	return lost


func _hear(raw: PackedVector2Array, speakers: PackedVector2Array) -> void:
	var at: int = _chunks * raw.size() % (speakers.size() - raw.size() + 1)
	_microphone._mic.conditioner.condition(raw, speakers.slice(at, at + raw.size()))
	_uncut.condition(raw, [])
	_chunks += 1
