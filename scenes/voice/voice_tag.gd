class_name VoiceTag
extends PanelContainer
## Another player and their voice: on the screen only while they talk, or all the
## time and with a volume slider in the voice panel.
##
## Tree: VoiceTag (PanelContainer)
##       '- Row (HBoxContainer) > Glyph (VoiceGlyph), Name, Way (WayMark), Volume (HSlider),
##          Percent

var voice: WizardVoice
var adjustable: bool = false

var _tint: Color

@onready var _glyph: VoiceGlyph = $Row/Glyph
@onready var _name: Label = $Row/Name
@onready var _way: WayMark = $Row/Way
@onready var _volume: HSlider = $Row/Volume
@onready var _percent: Label = $Row/Percent


func _ready() -> void:
	voice.tree_exiting.connect(queue_free)
	_tint = WizardPalette.variant_color(voice.slot).lightened(0.4)
	_name.text = WizardPalette.player_name(voice.slot)
	_name.add_theme_color_override(&"font_color", _tint)
	_way.visible = not adjustable
	_way.tint = _tint
	_volume.visible = adjustable
	_percent.visible = adjustable
	_volume.value = voice.volume
	_volume.value_changed.connect(func(volume: float) -> void:
		voice.set_volume(volume)
		VoiceSettings.keep_volume(voice.person, volume))
	if adjustable:
		add_theme_stylebox_override(&"panel", StyleBoxEmpty.new())
		return
	var plate: StyleBoxFlat = HudTheme.label_panel_style()
	plate.border_color = _tint
	add_theme_stylebox_override(&"panel", plate)
	size_flags_horizontal = Control.SIZE_SHRINK_END


func _process(_delta: float) -> void:
	visible = adjustable or voice.is_talking()
	_glyph.show_voice(voice.level(), _tint, voice.volume == 0.0)
	_way.place = voice.global_position
	_percent.text = "%d%%" % roundi(voice.volume * 100.0)
