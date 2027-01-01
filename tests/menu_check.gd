@abstract
class_name MenuCheck
extends RoomCheck
## Shared base of the checks that use the real menu and lobby: what is on
## screen, and the key, gamepad and mouse events that drive it.


## A lobby that is closing hears the keys until the frame ends.
func _until_menu(first_button: String = "CreateButton") -> void:
	await _until(func() -> bool:
		return _focused() == first_button and not current_scene.has_node(^"Lobby"))


## Name over each place, "" when it is free; empty when there is no lobby.
func _names() -> Array[String]:
	var names: Array[String] = []
	var pads: Node = null if current_scene == null else current_scene.get_node_or_null(^"Lobby/Pads")
	if pads != null and not pads.get_parent().is_queued_for_deletion():
		for pad: LobbyPad in pads.get_children():
			var tag: Label = pad.get_node(^"Tag/NameLabel") as Label
			names.append(tag.text if tag.is_visible_in_tree() else "")
	return names


func _status() -> String:
	return (current_scene.get_node(^"Screen/Menu/Column/Status") as Label).text


func _field() -> LineEdit:
	return current_scene.get_node(^"Screen/Menu/Column/JoinRow/AddressField") as LineEdit


func _focused() -> String:
	var control: Control = root.gui_get_focus_owner()
	return str(control.name) if control != null else ""


func _point_at(button: String) -> void:
	var target: Control = current_scene.get_node(^"Screen/Menu/Column").get_node(button) as Control
	var event: InputEventMouseMotion = InputEventMouseMotion.new()
	event.position = target.get_global_rect().get_center()
	event.global_position = event.position
	root.push_input(event, true)


func _type(text: String) -> void:
	for letter: String in text:
		_push_key(OS.find_keycode_from_string(letter), letter.unicode_at(0))


## The match scales its CanvasLayer, while the lobby scales the window.
static func click_control(control: Control) -> void:
	var viewport: Viewport = control.get_viewport()
	var point: Vector2 = control.get_global_transform_with_canvas() * (control.size * 0.5)
	var move: InputEventMouseMotion = InputEventMouseMotion.new()
	move.position = point
	move.global_position = point
	viewport.push_input(move, true)
	for pressed: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.global_position = point
		event.pressed = pressed
		viewport.push_input(event, true)
