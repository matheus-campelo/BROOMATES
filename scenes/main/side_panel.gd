class_name SidePanel
extends Control
## Choices over a part of the screen while everything goes on behind them. Who shows it
## also opens it; pause_menu, ui_cancel, BackButton and a click outside close it.
##
## Tree: SidePanel (Control, fills the window to catch a click outside)
##       '- Box (PanelContainer) > Rows (VBoxContainer) > ..., BackButton

signal toggled(opened: bool)

@export var way_back: String = "Voltar ao jogo"

## In the arena, whose controls go quiet while this is open: the match does not stop.
var player: PlayerInput = null


func _ready() -> void:
	theme = HudTheme.build()
	var frame: StyleBoxFlat = HudTheme.label_panel_style()
	frame.bg_color.a = 1.0  # a name in the arena would show behind the text
	frame.set_content_margin_all(24.0)
	($Box as PanelContainer).add_theme_stylebox_override(&"panel", frame)
	hide()
	(%BackButton as Button).text = way_back
	%BackButton.pressed.connect(set_open.bind(false))


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"pause_menu") or event.is_action_pressed(&"ui_cancel"):
		set_open(false)
		get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()  # the d-pad moves in here, it does not mute


## A click outside the box.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.is_pressed():
		set_open(false)
		if player != null:
			player.gate.skip_click(player)
		accept_event()


func set_open(opened: bool) -> void:
	visible = opened
	if player != null:
		player.set_local_enabled(not opened)
		if DisplayServer.get_name() != "headless":
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if opened else Input.MOUSE_MODE_CAPTURED
	toggled.emit(opened)
	if opened:
		_on_opened()


func _on_opened() -> void:
	find_next_valid_focus().grab_focus()
