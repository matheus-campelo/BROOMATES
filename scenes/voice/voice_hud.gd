class_name VoiceHud
extends Control
## Bottom right corner: how the player's own microphone is, who is talking, and in words
## the sounds that matter.
##
## Tree: VoiceHud (Control)
##       '- Column (VBoxContainer)
##            |- Captions (CaptionList)
##            |- Talkers (VoiceList)
##            '- Own (PanelContainer) > Row (VoiceChip)

@onready var _captions: CaptionList = $Column/Captions
@onready var _talkers: VoiceList = $Column/Talkers


func _ready() -> void:
	theme = HudTheme.build()
	($Column/Own as PanelContainer).add_theme_stylebox_override(
			&"panel", HudTheme.label_panel_style())


## The voice panel opens over both lists.
func show_heard(shown: bool) -> void:
	_captions.visible = shown
	_talkers.visible = shown
