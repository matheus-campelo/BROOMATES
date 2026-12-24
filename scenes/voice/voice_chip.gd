class_name VoiceChip
extends HBoxContainer
## How the player's own microphone is: a plate in the corner of the match, and what is
## written on the voice button of the lobby.
##
## Tree: VoiceChip (HBoxContainer) > Glyph (VoiceGlyph), Text (VBoxContainer) > State, Hint

## What opens the panel, said after what mutes.
@export var way_to_panel: String = "[Esc] voz"
@export var way_to_help: String = "[Esc] o que fazer"

## Over an amber button, where only ink can be read.
var on_amber: bool = false: set = _set_on_amber

@onready var _microphone: VoiceMicrophone = (get_node(^"/root/Voice") as ProximityVoice).microphone
@onready var _glyph: VoiceGlyph = $Glyph
@onready var _state: Label = $Text/State
@onready var _hint: Label = $Text/Hint


func _process(_delta: float) -> void:
	var wrong: bool = _microphone.muted or not _microphone.is_working()
	var tint: Color = (HudTheme.INK if on_amber else HudTheme.CORAL if wrong
			else HudTheme.AMBER if _microphone.is_talking() else HudTheme.CREAM)
	_glyph.show_voice(_microphone.sent_level(), tint, wrong)
	_state.add_theme_color_override(&"font_color", tint)
	_hint.text = "[N] mudo · %s" % way_to_panel
	if not _microphone.is_working():
		_state.text = "Sem microfone"
		_hint.text = way_to_help
	elif _microphone.muted:
		_state.text = "Mudo"
		_hint.text = "[N] voltar a falar · %s" % way_to_panel
	elif _microphone.is_talking():
		_state.text = "Falando"
	elif _microphone.push_to_talk:
		_state.text = "Segure [T] para falar"
	else:
		_state.text = "Microfone aberto"


func _set_on_amber(lit: bool) -> void:
	on_amber = lit
	for label: Label in [_state, _hint]:
		if lit:
			label.add_theme_constant_override(&"outline_size", 0)
			label.add_theme_color_override(&"font_shadow_color", Color.TRANSPARENT)
			label.add_theme_color_override(&"font_color", HudTheme.INK)
		else:
			label.remove_theme_constant_override(&"outline_size")
			label.remove_theme_color_override(&"font_shadow_color")
			label.remove_theme_color_override(&"font_color")
