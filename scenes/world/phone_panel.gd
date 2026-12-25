class_name PhonePanel
extends SidePanel
## What the phone of the village offers: the friends to invite, or the address of the
## room on a local network, which only the host knows.
##
## Tree: PhonePanel (phone_panel.tscn)
##       '- Box (PanelContainer) > Rows (VBoxContainer)
##            Title, Invites (InviteList), Room (RoomAddress), Elsewhere (Label), BackButton

var _has_dialed: bool = false

@onready var _net: NetworkManagerNode = get_node(^"/root/NetworkManager")
@onready var _audio: AudioManagerNode = get_node(^"/root/AudioManager")
@onready var _invites: InviteList = %Invites
@onready var _room: RoomAddress = %Room


func _on_opened() -> void:
	if not _has_dialed:
		_has_dialed = true
		_invites.visible = _net.transport.uses_invites()
		_room.visible = not _invites.visible and multiplayer.is_server()
		%Elsewhere.visible = not (_invites.visible or _room.visible)
		if _invites.visible:
			_invites.open(_net, _audio)
		elif _room.visible:
			_room.open(_net, _audio)
	super()
