class_name VersionLabel
extends Label
## Which build this is. Two friends can only play with the same one, so the text
## is the very value that the room's door compares.
##
## Tree: VersionLabel (Label), in the top corner: a 1080p window on Windows goes
## under the taskbar, which hides the bottom one.


func _ready() -> void:
	theme = HudTheme.build()
	text = "Versão %s" % (get_node(^"/root/NetworkManager") as NetworkManagerNode).door.version
