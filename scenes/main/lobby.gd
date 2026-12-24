class_name Lobby
extends Node3D
## Inside a room: one place on the dock per player, the address to share, and a
## way out. Shown by MainMenu over the menu's island.
##
## Tree: Lobby (Node3D)
##       |- Pads > Pad1..Pad4 (LobbyPad)
##       '- Screen (CanvasLayer) > Hud (Control)
##            Room (VBoxContainer: Caption, AddressButton, OtherAddress), LeaveButton
## Hears NetworkManager.peer_connected_game and peer_disconnected_game.

const COPIED_SEC: float = 1.2
const ARRIVAL_GAP_SEC: float = 0.22
const FIRST_ARRIVAL_SEC: float = 0.75

var net: NetworkManagerNode
var audio: AudioDirector

## Who was already in the room drops in one by one, once the camera is close.
var _opening: bool = true
var _pad_of: Dictionary[int, LobbyPad] = {}
var _address: String = ""
var _copied: Tween = null

@onready var _pads: Node3D = $Pads
@onready var _hud: Control = $Screen/Hud
@onready var _room: VBoxContainer = $Screen/Hud/Room
@onready var _address_button: JuicyButton = $Screen/Hud/Room/AddressButton
@onready var _other_address: Label = $Screen/Hud/Room/OtherAddress
@onready var _leave: JuicyButton = $Screen/Hud/LeaveButton


func _ready() -> void:
	_hud.theme = HudTheme.build()
	_show_addresses()
	_leave.pressed.connect(net.leave_room)
	_address_button.pressed.connect(_copy_address)
	for button: JuicyButton in [_address_button, _leave]:
		button.focus_entered.connect(audio.play_ui.bind(&"ui_click", 0.35, 1.25))
		button.pressed.connect(audio.play_ui.bind(&"ui_confirm"))
	for pad: LobbyPad in _pads.get_children():
		pad.landed.connect(_on_landed)
	net.peer_connected_game.connect(_on_peer_connected)
	net.peer_disconnected_game.connect(_on_peer_disconnected)
	# The players already in are announced right after the state that opened this
	# scene, in the same frame.
	set_deferred(&"_opening", false)
	_hud.modulate.a = 0.0
	create_tween().tween_property(_hud, ^"modulate:a", 1.0, 0.5).set_delay(0.8)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		net.leave_room()


## Only the host knows an address worth sharing.
func _show_addresses() -> void:
	_room.visible = net.state == NetworkManagerNode.HOSTING
	if not _room.visible:
		_leave.grab_focus()
		return
	var addresses: PackedStringArray = net.transport.room_addresses()
	_address = addresses[0] if not addresses.is_empty() else "127.0.0.1"
	_address_button.text = _address
	_other_address.visible = addresses.size() > 1
	if _other_address.visible:
		_other_address.text = "ou %s" % addresses[1]
	_address_button.grab_focus()


func _copy_address() -> void:
	DisplayServer.clipboard_set(_address)
	_address_button.text = "Copiado"
	if _copied != null:
		_copied.kill()
	_copied = create_tween()
	_copied.tween_callback(_address_button.set_text.bind(_address)).set_delay(COPIED_SEC)


func _on_peer_connected(peer_id: int) -> void:
	var slot: int = net.slot_of(peer_id)
	var pad: LobbyPad = _pads.get_child(slot) as LobbyPad
	_pad_of[peer_id] = pad
	pad.welcome(peer_id == multiplayer.get_unique_id(),
			FIRST_ARRIVAL_SEC + slot * ARRIVAL_GAP_SEC if _opening else 0.0)


func _on_peer_disconnected(peer_id: int) -> void:
	var pad: LobbyPad = _pad_of[peer_id]
	_pad_of.erase(peer_id)
	pad.farewell()
	audio.play_at(&"throw", pad.global_position)


func _on_landed(pad: LobbyPad) -> void:
	audio.play_at(&"land", pad.global_position, 1.2)
