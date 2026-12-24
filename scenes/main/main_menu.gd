class_name MainMenu
extends Node3D
## First screen of the game: open a room, enter a friend's, or play the M0 arena
## on this computer. Through Steam a friend's room is entered by accepting an
## invite; on a local network, by typing its address. While a room is open the
## lobby lives inside this scene, so the island, the camera and the music carry
## on without a cut.
##
## Tree: MainMenu (Node3D)
##       |- Backdrop (MenuBackdrop), Audio (AudioDirector)
##       |- Screen (CanvasLayer) > Menu (Control) > Column (VBoxContainer)
##       |    Title, Status, CreateButton, JoinButton,
##       |    JoinRow (AddressField, EnterButton), TrainingButton, QuitButton
##       |- Curtain (CanvasLayer) > Shade (ColorRect)
##       '- Lobby (only while in a room)
## Hears NetworkManager.connection_state_changed; calls create_room, join_room
## and leave_room. The host's lobby asks for the match; the guests hear
## match_started and follow it into the arena.

const LOBBY_SCENE: PackedScene = preload("res://scenes/main/lobby.tscn")
const TRAINING_PATH: String = "res://scenes/main/game_world.tscn"
const ONLINE_PATH: String = "res://scenes/main/online_world.tscn"
## Long enough to see everyone thrown into the sky.
const DEPARTURE_SEC: float = 0.75
const DESIGN_SIZE: Vector2 = Vector2(1920.0, 1080.0)
const HIDDEN_SHIFT: float = -160.0
const MESSAGES: Dictionary[StringName, String] = {
	NetworkManagerNode.ERROR_CANNOT_HOST: "Já existe uma sala aberta neste computador.",
	NetworkManagerNode.ERROR_BAD_ADDRESS: "Endereço inválido. Exemplo: 192.168.0.10",
	NetworkManagerNode.ERROR_UNREACHABLE: "Essa sala não respondeu.",
	NetworkManagerNode.ERROR_ROOM_FULL: "Essa sala já está cheia.",
	NetworkManagerNode.ERROR_HOST_LEFT: "O anfitrião fechou a sala.",
}
const STEAM_LOST: String = "A Steam está sem conexão."
const STEAM_MISSING: String = "Para chamar amigos, abra a Steam e reinicie o jogo."

var _lobby: Lobby = null
var _slide: Tween = null
var _shake: Tween = null
var _curtain: Tween = null
var _column_x: float = 0.0

@onready var _net: NetworkManagerNode = get_node(^"/root/NetworkManager")
@onready var _backdrop: MenuBackdrop = $Backdrop
@onready var _audio: AudioDirector = $Audio
@onready var _menu: Control = $Screen/Menu
@onready var _column: VBoxContainer = $Screen/Menu/Column
@onready var _status: Label = $Screen/Menu/Column/Status
@onready var _create: JuicyButton = $Screen/Menu/Column/CreateButton
@onready var _join: JuicyButton = $Screen/Menu/Column/JoinButton
@onready var _join_row: HBoxContainer = $Screen/Menu/Column/JoinRow
@onready var _address: LineEdit = $Screen/Menu/Column/JoinRow/AddressField
@onready var _enter: JuicyButton = $Screen/Menu/Column/JoinRow/EnterButton
@onready var _training: JuicyButton = $Screen/Menu/Column/TrainingButton
@onready var _quit: JuicyButton = $Screen/Menu/Column/QuitButton
@onready var _shade: ColorRect = $Curtain/Shade


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_menu.theme = HudTheme.build()
	_column_x = _column.position.x
	_status.add_theme_stylebox_override(&"normal", HudTheme.label_panel_style())
	_fold_join_row()
	_address.visible = not _by_invite()
	_create.pressed.connect(_net.create_room)
	_join.pressed.connect(_open_join_row)
	_enter.pressed.connect(_enter_or_cancel)
	_address.text_submitted.connect(func(_text: String) -> void: _enter_or_cancel())
	_address.gui_input.connect(_on_field_input)
	_training.pressed.connect(_leave_for.bind(TRAINING_PATH))
	_quit.pressed.connect(get_tree().quit)
	for button: JuicyButton in [_create, _join, _enter, _training, _quit]:
		button.sound_through(_audio)
	_net.connection_state_changed.connect(_on_state_changed)
	_net.match_started.connect(_depart)
	# NetworkManager hears it first and is already looking for the room.
	_net.transport.invite_accepted.connect(_show_search.unbind(1))
	get_window().size_changed.connect(_fit_window)
	_fit_window()
	_backdrop.glide_to(&"MenuView", 2.6)
	_create.grab_focus()
	_on_state_changed(_net.state)
	if _status.text.is_empty() and not _by_invite() and not NetworkManagerNode.lan_requested():
		_say(STEAM_MISSING, HudTheme.CREAM)
	# An invite accepted in the arena opens this scene with the search under way.
	_show_search()


func _exit_tree() -> void:
	get_window().content_scale_factor = 1.0


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"ui_cancel") or _lobby != null or not _join_row.visible:
		return
	get_viewport().set_input_as_handled()
	if _net.state == NetworkManagerNode.CONNECTING:
		_net.leave_room()
	else:
		_close_join_row()


## The project draws UI in raw pixels, so the menu is scaled here to look the
## same from a small laptop to 4K.
func _fit_window() -> void:
	var window: Window = get_window()
	var ratio: Vector2 = Vector2(window.size) / DESIGN_SIZE
	var factor: float = minf(ratio.x, ratio.y)
	if factor > 0.0 and not is_equal_approx(window.content_scale_factor, factor):
		window.content_scale_factor = factor


func _on_state_changed(state: StringName) -> void:
	if state == NetworkManagerNode.CONNECTING:
		return
	_say("")
	if _lobby != null:
		_close_lobby()
	_set_joining(false)
	if state != NetworkManagerNode.OFFLINE:
		_open_lobby()
	elif _net.last_error == NetworkManagerNode.ERROR_CANNOT_HOST and _by_invite():
		_complain(STEAM_LOST)
	elif MESSAGES.has(_net.last_error):
		_complain(MESSAGES[_net.last_error])


func _by_invite() -> bool:
	return _net.transport.uses_invites()


func _open_lobby() -> void:
	_show_menu(false)
	_backdrop.glide_to(&"LobbyView", 1.7)
	_backdrop.flyby.set_away(true)
	_lobby = LOBBY_SCENE.instantiate() as Lobby
	_lobby.net = _net
	_lobby.audio = _audio
	_lobby.start_pressed.connect(_depart)
	add_child(_lobby)


func _close_lobby() -> void:
	_lobby.queue_free()
	_lobby = null
	_fold_join_row()
	_show_menu(true)
	_backdrop.glide_to(&"MenuView", 1.7)
	_backdrop.flyby.set_away(false)
	_create.grab_focus()


func _open_join_row() -> void:
	_join.hide()
	_join_row.show()
	if _address.text.is_empty() and DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		var copied: String = DisplayServer.clipboard_get().strip_edges()
		if _net.transport.is_valid_address(copied):
			_address.text = copied
	_address.grab_focus()
	_address.caret_column = _address.text.length()


func _close_join_row() -> void:
	_say("")
	_fold_join_row()
	_join.grab_focus()


func _fold_join_row() -> void:
	_join_row.hide()
	_join.visible = not _by_invite()


## The field keeps the first Esc to itself, to stop editing: one press has to
## be enough to go back.
func _on_field_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") and _address.editable:
		_address.accept_event()
		_close_join_row()


func _enter_or_cancel() -> void:
	if _net.state == NetworkManagerNode.CONNECTING:
		_net.leave_room()
	else:
		_net.join_room(_address.text)
		_show_search()


func _show_search() -> void:
	if _net.state != NetworkManagerNode.CONNECTING:
		return
	if _shade.visible:
		_draw_curtain(0.0, _shade.hide)
		_show_menu(true)
	_say("Procurando a sala...", HudTheme.CREAM)
	_join.hide()
	_join_row.show()
	_set_joining(true)


func _set_joining(joining: bool) -> void:
	_enter.text = "Cancelar" if joining else "Entrar"
	_address.editable = not joining
	for button: JuicyButton in [_create, _training, _quit]:
		button.set_usable(not joining)
	if joining:
		_enter.grab_focus()
	elif _join_row.visible and _by_invite():
		_fold_join_row()
		_create.grab_focus()
	elif _join_row.visible:
		_address.grab_focus()


func _depart() -> void:
	_lobby.depart()
	_leave_for(ONLINE_PATH, DEPARTURE_SEC)


func _leave_for(scene_path: String, delay_sec: float = 0.0) -> void:
	_show_menu(false)
	_shade.modulate.a = 0.0
	_shade.show()
	_draw_curtain(1.0, get_tree().change_scene_to_file.bind(scene_path), delay_sec)


## An invite can arrive with the curtain half closed: the last call wins.
func _draw_curtain(alpha: float, then: Callable, delay_sec: float = 0.0) -> void:
	if _curtain != null:
		_curtain.kill()
	_curtain = create_tween()
	_curtain.tween_property(_shade, ^"modulate:a", alpha, 0.35).set_delay(delay_sec)
	_curtain.tween_callback(then)


func _show_menu(shown: bool) -> void:
	if _slide != null:
		_slide.kill()
	_menu.show()
	_menu.mouse_behavior_recursive = (Control.MOUSE_BEHAVIOR_INHERITED if shown
			else Control.MOUSE_BEHAVIOR_DISABLED)
	_menu.focus_behavior_recursive = (Control.FOCUS_BEHAVIOR_INHERITED if shown
			else Control.FOCUS_BEHAVIOR_DISABLED)
	_slide = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_slide.tween_property(_menu, ^"position:x", 0.0 if shown else HIDDEN_SHIFT, 0.4)
	_slide.tween_property(_menu, ^"modulate:a", 1.0 if shown else 0.0, 0.3)
	if not shown:
		_slide.chain().tween_callback(_menu.hide)


func _say(message: String, color: Color = HudTheme.CORAL) -> void:
	_status.text = message
	# Transparent, not hidden: hiding it would move every button below.
	_status.modulate.a = 0.0 if message.is_empty() else 1.0
	_status.add_theme_color_override(&"font_color", color)


func _complain(message: String) -> void:
	_say(message)
	_audio.play_ui(&"ui_denied")
	if _shake != null:
		_shake.kill()
	_shake = create_tween()
	for offset: float in [-16.0, 13.0, -9.0, 5.0, 0.0]:
		_shake.tween_property(_column, ^"position:x", _column_x + offset, 0.05)
