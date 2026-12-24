class_name VoiceHud
extends Control
## Bottom right corner: how the player's own microphone is and who is talking.
##
## Tree: VoiceHud (Control)
##       '- Column (VBoxContainer)
##            |- Talkers (VoiceList)
##            '- Own (PanelContainer) > Row (VoiceChip)

@onready var _talkers: VoiceList = $Column/Talkers


func _ready() -> void:
	theme = HudTheme.build()
	($Column/Own as PanelContainer).add_theme_stylebox_override(
			&"panel", HudTheme.label_panel_style())


## The voice panel opens over this list, with the same names in it.
func show_talkers(shown: bool) -> void:
	_talkers.visible = shown
