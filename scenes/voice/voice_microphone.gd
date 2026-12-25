class_name VoiceMicrophone
extends Node
## This computer's microphone: opens the device, decides when it is heard and
## hands out the packets of two-voip.
##
## Tree: VoiceMicrophone (Node)
##       |- TwoVoipMic (two_voip_mic.tscn)
##       '- Switches (CanvasLayer, hidden): the buttons two-voip is driven by, except
##          Power, because only this script opens and closes the device

signal packet_ready(packet: PackedByteArray)

const TwoVoipMic = preload("res://addons/twovoip/voiphelper/two_voip_mic.gd")
const SAMPLE_RATE: int = 48000
const FRAME_MSEC: int = 20
const CHANNELS: int = 1
const BITRATE: int = 12000
const COMPLEXITY: int = 5
const EXPECTED_LOSS_PCT: int = 5
## An open device delivers sound all the time, silence included.
const DEAD_AFTER_SEC: float = 2.0
## Speaker sound still waiting for the echo cut after a whole second is late, and not
## just the uneven pace of the two devices.
const SPARE_WINDOW_SEC: float = 1.0
const MAX_SPARE_SEC: float = 0.01
## The echo cut takes 8 s of sound to settle, 2 of them to notice it is stereo.
const WARM_UP_SEC: float = 10.0

var push_to_talk: bool = false
## Push-to-talk is being held.
var held: bool = false
var muted: bool = false
## Nobody hears a wizard that is falling into the abyss.
var falling: bool = false

var _device: String = VoiceSettings.ANY_DEVICE
## Somebody may be listening, so the device should be open.
var _is_wanted: bool = false
var _is_open: bool = false
var _last_heard: float = 0.0
var _quiet_sec: float = 0.0
var _spare_window_sec: float = 0.0
var _spare_frames: Array[int] = []

@onready var _mic: TwoVoipMic = $TwoVoipMic
@onready var _talk: Button = $Switches/Talk
@onready var _voice_activity: Button = $Switches/VoiceActivity


func _ready() -> void:
	# Speech kept from before the voice was detected would delay the whole sentence.
	_mic.lead_time = 0.0
	_mic.transmit_audio_packet.connect(packet_ready.emit)
	_mic.init_voip_mic(false, $Switches/Power as Button, $Switches/Device as OptionButton,
			_talk, _voice_activity, $Switches/EchoCancel as Button,
			$Switches/Denoise as Button, $Switches/Gain as Button, null)
	_configure()


func _process(delta: float) -> void:
	var open: bool = is_working() and not muted and not falling
	_voice_activity.button_pressed = open and not push_to_talk
	if not _voice_activity.button_pressed:
		_talk.toggle_mode = true  # two-voip clears it, and then it cannot be pressed from code
		_talk.button_pressed = open and held
	if int(AudioServer.get_input_mix_rate()) != int(_mic.input_mix_rate):
		_configure()
	# Not its count of chunks: when the device stops in the middle of a sentence,
	# two-voip fills the gap with silent ones for as long as it lasts.
	var quiet: bool = _is_open and _mic.predicted_first_frame_time == _last_heard
	_quiet_sec = _quiet_sec + delta if quiet else 0.0
	_last_heard = _mic.predicted_first_frame_time
	if _mic.echo_cancel_enabled:
		_keep_up_with_the_speaker(delta)


func _notification(what: int) -> void:
	# The way back from the system's microphone settings.
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and _is_wanted and not is_working():
		reopen()


func _exit_tree() -> void:
	AudioServer.set_input_device_active(false)


## False when there is no microphone or the system does not let the game use it.
func is_working() -> bool:
	return _is_open and _quiet_sec < DEAD_AFTER_SEC


func is_talking() -> bool:
	return _mic.currentlytalking


## Loudness (RMS) of the last 20 ms, heard by the others or not.
func level() -> float:
	return _mic.conditioner.get_rms() if is_working() and _last_heard > 0.0 else 0.0


## How loud the others are hearing it: 0 while this player is silent to them.
func sent_level() -> float:
	return level() if is_talking() else 0.0


func use_device(device: String) -> void:
	_device = device
	reopen()


func close() -> void:
	_is_wanted = false
	_is_open = false
	AudioServer.set_input_device_active(false)


func reopen() -> void:
	_is_wanted = true
	# Godot counts a device that failed to open as open, and would not try again.
	AudioServer.set_input_device_active(false)
	_is_open = AudioServer.set_input_device_active(true) == OK
	# Only now: on Linux the first opening forgets a device chosen before it.
	AudioServer.input_device = VoiceSettings.plugged_in(_device, AudioServer.get_input_device_list())


## What somebody needs to understand a sentence from here on.
func sentence_so_far() -> Array[PackedByteArray]:
	return _mic.request_audio_packet_midstream()


## The echo cut only finds an echo whose sound it was given first. When the speaker
## skips, or its clock runs faster than the microphone's, two-voip gives it that sound
## later and later, and never catches up by itself.
func _keep_up_with_the_speaker(delta: float) -> void:
	_spare_frames.append(_mic.mastercapture.get_frames_available()
			- AudioServer.get_input_frames_available())
	_spare_window_sec += delta
	if _spare_window_sec < SPARE_WINDOW_SEC:
		return
	var late: int = _spare_frames.min()
	if late > MAX_SPARE_SEC * AudioServer.get_mix_rate():
		_mic.mastercapture.get_buffer(late)
	_spare_frames.clear()
	_spare_window_sec = 0.0


## Every device has its own rate, and two-voip only reads it when it builds these.
func _configure() -> void:
	_mic.conditioner = null
	_mic.set_opus_values(SAMPLE_RATE, FRAME_MSEC, CHANNELS, BITRATE, COMPLEXITY, true,
			EXPECTED_LOSS_PCT, TwoVoipMic.ConditionerBackend.WEBRTC)
	_warm_up_the_echo_cut()


## A new echo cut takes all that the speakers play for an echo, even the ambience, and
## the player's first words go with it. It only stops after seconds of sound that did not
## come back, so it gets them here, before anybody talks. The two sides differ because it
## starts over when they first do, and again after five minutes in which they do not: the
## panner on the Master bus keeps them apart by a hair. The microphone hisses like a real
## one: after pure silence the cut would take more from two people talking at once.
func _warm_up_the_echo_cut() -> void:
	var hiss: PackedVector2Array = []
	for frame: int in _mic.audio_chunk_size:
		hiss.append(Vector2.ONE * randf_range(-0.005, 0.005))
	var speakers: PackedVector2Array = hiss.duplicate()
	speakers.fill(Vector2(0.03, 0.0))
	for chunk: int in int(WARM_UP_SEC * 1000.0 / FRAME_MSEC):
		_mic.conditioner.condition(hiss, speakers)
