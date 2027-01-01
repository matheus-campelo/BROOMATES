extends "res://addons/twovoip/voiphelper/two_voip_speaker.gd"
## The speaker of two-voip, which decodes whatever a room member sends and writes an error for
## each packet that Opus cannot read. Here the first one ends the decoding of that sentence.
##
## Tree: WizardVoice '- TwoVoipSpeaker (two_voip_speaker.tscn, with this script)

## Nothing more of the sentence is decoded. A new sentence takes it back.
var refused: bool = false
## Once per player, or garbage sentence after sentence would fill the log.
var _told: bool = false


func push_opus_packet(packet: PackedByteArray, begin: int, decode_fec: int) -> int:
	return -1 if refused else int(super(packet, begin, decode_fec))


func report_opus_error(opus_error: int) -> void:
	refused = true
	# As two-voip ends a sentence whose end never came: what was decoded plays out.
	if audio_stream_playback_opus != null:
		audio_stream_playback_opus.finish_episode()
	if packet_orderer != null:
		packet_orderer.clear()
	inopusstream = false
	if not _told:
		_told = true
		push_warning("Voice packet that Opus cannot read (%d): its sentence is dropped." % opus_error)
