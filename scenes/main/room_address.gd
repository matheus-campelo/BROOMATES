class_name RoomAddress
extends VBoxContainer
## The address a friend on the same network types to enter this room; pressing it
## copies it. Only the host knows it.
##
## Tree: RoomAddress (VBoxContainer) > Caption, AddressButton (JuicyButton), OtherAddress

var _address: String = ""

@onready var _button: JuicyButton = $AddressButton
@onready var _other: Label = $OtherAddress


func open(net: NetworkManagerNode, audio: AudioManagerNode) -> void:
	var addresses: PackedStringArray = net.transport.room_addresses()
	_address = addresses[0] if not addresses.is_empty() else "127.0.0.1"
	_button.text = _address
	_other.visible = addresses.size() > 1
	if _other.visible:
		_other.text = tr("ou %s") % addresses[1]
	_button.pressed.connect(_copy)
	_button.grab_focus()
	_button.sound_through(audio)  # after it, or opening would click


func _copy() -> void:
	DisplayServer.clipboard_set(_address)
	_button.answer("Copiado")
