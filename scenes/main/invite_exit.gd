class_name InviteExit
extends Node
## Takes the player to the main menu when they accept an invite in the middle of
## something else: the menu shows the search and opens the friend's lobby.
## Every scene that is not the main menu has one.


func _ready() -> void:
	var net: NetworkManagerNode = get_node(^"/root/NetworkManager") as NetworkManagerNode
	net.connection_state_changed.connect(_on_state_changed)
	# An invite heard while this scene was loading is already being followed.
	# Deferred: the tree cannot change scene while this one is still entering it.
	_on_state_changed.call_deferred(net.state)


func _on_state_changed(state: StringName) -> void:
	if state == NetworkManagerNode.CONNECTING:
		get_tree().change_scene_to_file(
				str(ProjectSettings.get_setting("application/run/main_scene")))
