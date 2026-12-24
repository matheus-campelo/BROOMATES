class_name VoiceHud
extends Control
## Bottom right corner: how the player's own microphone is and who is talking.
##
## Tree: VoiceHud (Control)
##       '- Column (VBoxContainer)
##            |- Talkers (VoiceList)
##            '- Own (PanelContainer) > Row > Glyph (VoiceGlyph), Text > State, Hint

const HINT: String = "[N] mudo · [Esc] voz"

@onready var _voice: ProximityVoice = owner as ProximityVoice
@onready var _talkers: VoiceList = $Column/Talkers
@onready var _own: PanelContainer = $Column/Own
@onready var _glyph: VoiceGlyph = $Column/Own/Row/Glyph
@onready var _state: Label = $Column/Own/Row/Text/State
@onready var _hint: Label = $Column/Own/Row/Text/Hint


func _ready() -> void:
	theme = HudTheme.build()
	_own.add_theme_stylebox_override(&"panel", HudTheme.label_panel_style())
	_voice.voice_added.connect(_talkers.add)


## The voice panel opens over this list, with the same names in it.
func show_talkers(shown: bool) -> void:
	_talkers.visible = shown


func _process(_delta: float) -> void:
	var microphone: VoiceMicrophone = _voice.microphone
	var wrong: bool = microphone.muted or not microphone.is_working()
	var tint: Color = HudTheme.CORAL if wrong \
			else HudTheme.AMBER if microphone.is_talking() else HudTheme.CREAM
	_glyph.show_voice(microphone.level() if microphone.is_talking() else 0.0, tint, wrong)
	_state.add_theme_color_override(&"font_color", tint)
	_hint.text = HINT
	if not microphone.is_working():
		_state.text = "Sem microfone"
		_hint.text = "[Esc] o que fazer"
	elif microphone.muted:
		_state.text = "Mudo"
		_hint.text = "[N] voltar a falar · [Esc] voz"
	elif microphone.is_talking():
		_state.text = "Falando"
	elif microphone.push_to_talk:
		_state.text = "Segure [T] para falar"
	else:
		_state.text = "Microfone aberto"
