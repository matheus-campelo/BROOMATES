class_name InviteExit
extends Node
## Takes the player to the main menu when they accept an invite in the middle of
## something else: the menu shows the search and opens the friend's lobby.
## Every scene that is not the main menu has one.


func _ready() -> void:
	var net: NetworkManagerNode = get_node(^"/root/NetworkManager") as NetworkManagerNode
	net.connection_state_changed.connect(_on_state_changed)
	# An invite heard while this scene was loading is already being followed.
	_on_state_changed(net.state)


## Deferred: the tree cannot change scene while this one is still entering it.
func _on_state_changed(state: StringName) -> void:
	if state == NetworkManagerNode.CONNECTING:
		_leave.call_deferred()


## Accepting an invite in a match ends its room first, and by now WizardCrew has
## gone to the menu for that: opening it again would load it twice.
func _leave() -> void:
	if is_inside_tree():
		get_tree().change_scene_to_file(
				str(ProjectSettings.get_setting("application/run/main_scene")))
