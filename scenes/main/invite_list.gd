class_name InviteList
extends VBoxContainer
## The friends who are online and not in the room, side by side: pressing one calls
## that friend in. Follows who comes and goes while the room is open.
##
## Tree: InviteList (VBoxContainer)
##       |- Caption (Label)
##       |- Scroll (ScrollContainer) > Margin (MarginContainer)
##       |    '- Friends (HBoxContainer: one JuicyButton per friend)
##       '- Refresh (Timer)

const FRIEND_SIZE: Vector2 = Vector2(320.0, 72.0)
const FRIEND_FONT_SIZE: int = 28
const CAPTION: String = "Convidar amigos"
const NOBODY: String = "Nenhum amigo online na Steam"
const ALL_HERE: String = "Os amigos online já estão aqui"

var _net: NetworkManagerNode
var _audio: AudioManagerNode
var _button_of: Dictionary[int, JuicyButton] = {}

@onready var _caption: Label = $Caption
@onready var _scroll: ScrollContainer = $Scroll
@onready var _friends: HBoxContainer = $Scroll/Margin/Friends
@onready var _refresh: Timer = $Refresh


func open(net: NetworkManagerNode, audio: AudioManagerNode) -> void:
	_net = net
	_audio = audio
	_net.peer_connected_game.connect(_show_friends.unbind(1))
	_net.peer_disconnected_game.connect(_show_friends.unbind(1))
	_refresh.timeout.connect(_show_friends)
	_refresh.start()
	_show_friends()
	if _friends.get_child_count() > 0:
		(_friends.get_child(0) as JuicyButton).grab_focus()


func _show_friends() -> void:
	var online: Dictionary[int, String] = _net.transport.online_friends()
	var missing: Array[int] = online.keys().filter(
			func(friend_id: int) -> bool: return not _net.has_person(str(friend_id)))
	for friend_id: int in _button_of.keys():
		if not missing.has(friend_id):
			_remove(friend_id)
	for place: int in missing.size():
		if not _button_of.has(missing[place]):
			_add(missing[place], online[missing[place]])
		_friends.move_child(_button_of[missing[place]], place)
	_caption.text = CAPTION
	if missing.is_empty():
		_caption.text = NOBODY if online.is_empty() else ALL_HERE


func _add(friend_id: int, friend_name: String) -> void:
	var button: JuicyButton = JuicyButton.new()
	button.text = friend_name
	button.custom_minimum_size = FRIEND_SIZE
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	button.add_theme_font_size_override(&"font_size", FRIEND_FONT_SIZE)
	button.lean_from = 0.5
	button.sound_through(_audio)
	button.focus_entered.connect(_make_room_for.bind(button))
	button.pressed.connect(_invite.bind(friend_id))
	_friends.add_child(button)
	_button_of[friend_id] = button
	button.pop_in()


## The scroll follows the focus only up to the button's own edge, and a focused
## button leans out past it.
func _make_room_for(button: JuicyButton) -> void:
	var left: float = button.position.x
	var right: float = left + button.size.x + 2.0 * _friends.position.x
	if right > _scroll.size.x:
		_scroll.scroll_horizontal = clampi(
			_scroll.scroll_horizontal, roundi(right - _scroll.size.x), roundi(left)
		)


## A gamepad has nothing to move from once the focused button is gone.
func _remove(friend_id: int) -> void:
	var button: JuicyButton = _button_of[friend_id]
	_button_of.erase(friend_id)
	if button.has_focus():
		button.find_prev_valid_focus().grab_focus()
	_friends.remove_child(button)
	button.queue_free()


func _invite(friend_id: int) -> void:
	var button: JuicyButton = _button_of[friend_id]
	if button.is_answering():
		return
	if _net.transport.invite(friend_id):
		button.answer(tr("Convite enviado"))
	else:
		button.answer(tr("Não foi enviado"))
		_audio.play_ui(&"ui_denied")
