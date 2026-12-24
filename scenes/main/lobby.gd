class_name Lobby
extends Node3D
## Inside a room: one place on the dock per player, a way to call friends (an
## invite, or the address on a local network), a way out, the player's own microphone
## and, for the host, the start. Shown by MainMenu over the menu's island.
##
## Tree: Lobby (Node3D)
##       |- Pads > Pad1..Pad4 (LobbyPad)
##       '- Screen (CanvasLayer)
##            |- Hud (Control)
##            |    Room (VBoxContainer: Caption, AddressButton, OtherAddress),
##            |    Invites (InviteList), VoiceButton (JuicyButton) > Chip (VoiceChip),
##            |    LeaveButton, StartButton
##            '- VoicePanel (takes the place of Hud while it is open)
## Hears NetworkManager.peer_connected_game and peer_disconnected_game.

signal start_pressed

const MIN_PLAYERS: int = 2
const LAUNCH_GAP_SEC: float = 0.09
const ARRIVAL_GAP_SEC: float = 0.22
const FIRST_ARRIVAL_SEC: float = 0.75

var net: NetworkManagerNode
var audio: AudioManagerNode

## Who was already in the room drops in one by one, once the camera is close.
var _opening: bool = true
var _pad_of: Dictionary[int, LobbyPad] = {}
var _address: String = ""

@onready var _pads: Node3D = $Pads
@onready var _hud: Control = $Screen/Hud
@onready var _room: VBoxContainer = $Screen/Hud/Room
@onready var _address_button: JuicyButton = $Screen/Hud/Room/AddressButton
@onready var _other_address: Label = $Screen/Hud/Room/OtherAddress
@onready var _invites: InviteList = $Screen/Hud/Invites
@onready var _leave: JuicyButton = $Screen/Hud/LeaveButton
@onready var _start: JuicyButton = $Screen/Hud/StartButton
@onready var _voice: ProximityVoice = get_node(^"/root/Voice")
@onready var _voice_button: JuicyButton = $Screen/Hud/VoiceButton
@onready var _chip: VoiceChip = $Screen/Hud/VoiceButton/Chip
@onready var _panel: VoicePanel = $Screen/VoicePanel


func _ready() -> void:
	_hud.theme = HudTheme.build()
	_show_way_in()
	_leave.pressed.connect(net.leave_room)
	_start.pressed.connect(start_pressed.emit)
	_start.visible = net.state == NetworkManagerNode.HOSTING
	_start.set_usable(false)
	_address_button.pressed.connect(_copy_address)
	_set_up_voice()
	for button: JuicyButton in [_address_button, _leave, _voice_button, _start]:
		button.sound_through(audio)
	for pad: LobbyPad in _pads.get_children():
		pad.landed.connect(_on_landed)
	net.peer_connected_game.connect(_on_peer_connected)
	net.peer_disconnected_game.connect(_on_peer_disconnected)
	# An invite accepted outside the menu can be answered before this scene opens.
	for slot: int in NetworkManagerNode.MAX_PLAYERS:
		if net.peer_at(slot) > 0:
			_on_peer_connected(net.peer_at(slot))
	# Otherwise the players already in are announced right after the state that
	# opened this scene, in the same frame.
	set_deferred(&"_opening", false)
	_hud.modulate.a = 0.0
	create_tween().tween_property(_hud, ^"modulate:a", 1.0, 0.5).set_delay(0.8)


func _process(_delta: float) -> void:
	var microphone: VoiceMicrophone = _voice.microphone
	microphone.held = not _panel.visible and Input.is_action_pressed(&"voice_ptt")
	for peer_id: int in _pad_of:
		var voice: WizardVoice = _voice.voices.get(peer_id)
		if voice != null:
			_pad_of[peer_id].show_voice(voice.level(), voice.is_talking())
		elif peer_id == multiplayer.get_unique_id():
			_pad_of[peer_id].show_voice(microphone.sent_level(), microphone.is_talking())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		net.leave_room()
	elif event.is_action_pressed(&"pause_menu"):  # Start: Esc is the way out of here
		_panel.set_open(true)
	elif event is InputEventKey and event.is_action_pressed(&"voice_mute_toggle"):
		# Not from the gamepad, whose d-pad walks between the buttons here.
		_voice.microphone.muted = not _voice.microphone.muted


## Into the arena: everyone is thrown off the island, one right after the other.
func depart() -> void:
	set_process_unhandled_input(false)
	net.peer_connected_game.disconnect(_on_peer_connected)
	net.peer_disconnected_game.disconnect(_on_peer_disconnected)
	_hud.hide()
	_panel.hide()
	var launch: Tween = create_tween()
	for peer_id: int in _pad_of.keys():
		launch.tween_callback(_throw.bind(peer_id))
		launch.tween_interval(LAUNCH_GAP_SEC)


func _set_up_voice() -> void:
	if not _start.visible:
		_voice_button.offset_top = _start.offset_top
		_voice_button.offset_bottom = _start.offset_bottom
	_voice_button.pressed.connect(_panel.set_open.bind(true))
	_voice_button.focus_entered.connect(_chip.set.bind(&"on_amber", true))
	_voice_button.focus_exited.connect(_chip.set.bind(&"on_amber", false))
	_panel.toggled.connect(func(opened: bool) -> void:
		_hud.visible = not opened
		if not opened:
			_voice_button.grab_focus())


## Anyone in the room can invite, but only the host knows an address to type.
func _show_way_in() -> void:
	_leave.grab_focus()
	_invites.visible = net.transport.uses_invites()
	_room.visible = not _invites.visible and net.state == NetworkManagerNode.HOSTING
	if _invites.visible:
		_invites.open(net, audio)
	elif _room.visible:
		_show_addresses()


func _show_addresses() -> void:
	var addresses: PackedStringArray = net.transport.room_addresses()
	_address = addresses[0] if not addresses.is_empty() else "127.0.0.1"
	_address_button.text = _address
	_other_address.visible = addresses.size() > 1
	if _other_address.visible:
		_other_address.text = "ou %s" % addresses[1]
	_address_button.grab_focus()


func _copy_address() -> void:
	DisplayServer.clipboard_set(_address)
	_address_button.answer("Copiado")


func _on_peer_connected(peer_id: int) -> void:
	var slot: int = net.slot_of(peer_id)
	var pad: LobbyPad = _pads.get_child(slot) as LobbyPad
	_pad_of[peer_id] = pad
	pad.welcome(peer_id == multiplayer.get_unique_id(),
			FIRST_ARRIVAL_SEC + slot * ARRIVAL_GAP_SEC if _opening else 0.0)
	_start.set_usable(_pad_of.size() >= MIN_PLAYERS)


func _on_peer_disconnected(peer_id: int) -> void:
	_throw(peer_id)
	_start.set_usable(_pad_of.size() >= MIN_PLAYERS)


func _throw(peer_id: int) -> void:
	var pad: LobbyPad = _pad_of[peer_id]
	_pad_of.erase(peer_id)
	pad.farewell()
	audio.play_at(&"throw", pad.global_position)


func _on_landed(pad: LobbyPad) -> void:
	audio.play_at(&"land", pad.global_position, 1.2)
