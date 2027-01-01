class_name VoiceHud
extends Control
## Bottom right corner: how the player's own microphone is, who is talking, and in words
## the sounds that matter.
##
## Tree: VoiceHud (Control)
##       '- Column (VBoxContainer)
##            |- Captions (CaptionList)
##            |- Talkers (VoiceList), as tall as the prompt of the PlayerHud even when empty,
##            |  so that no caption covers it
##            '- Own (PanelContainer) > Row (VoiceChip)

func _ready() -> void:
	theme = HudTheme.build()
	($Column/Own as PanelContainer).add_theme_stylebox_override(
			&"panel", HudTheme.label_panel_style())
