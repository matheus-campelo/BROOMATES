class_name PingWheel
extends Control
## Radial ping wheel with 6 slices (M2.13, GDD 3.6). Uses exclusively the
## existing ping_wheel action (V / RS); never pauses the game.
##
## Tree: PingWheel (Control, fills FittedLayer viewport, mouse_filter=IGNORE)
##       '- Wheel (Control, centered 420x420)
##            |- CenterLabel (Label)
##            '- SliceLabel0..SliceLabel5 (Label)

signal ping_chosen(kind: int)
signal cancelled()

const DEADZONE: float = 0.25
const SLICE_COUNT: int = WorldPing.KIND_COUNT
const WHEEL_RADIUS: float = 148.0
const INNER_RADIUS: float = 54.0
const LABEL_RADIUS: float = 112.0
const MOUSE_GAIN: float = 0.015

var _open: bool = false
var _blocked: bool = false
var _selected: int = -1
var _virtual_vec: Vector2 = Vector2.ZERO
var _slice_labels: Array[Label] = []

@onready var _wheel: Control = $Wheel
@onready var _center_label: Label = $Wheel/CenterLabel


func _ready() -> void:
	theme = HudTheme.build()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wheel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wheel.visible = false
	_center_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slice_labels.clear()
	for index: int in SLICE_COUNT:
		var lbl: Label = _wheel.get_node_or_null("SliceLabel%d" % index) as Label
		if lbl != null:
			lbl.text = WorldPing.label_for(index)
			lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_slice_labels.append(lbl)
	_layout_wheel()
	resized.connect(_layout_wheel)
	_wheel.draw.connect(_draw_wheel)


func _layout_wheel() -> void:
	if _wheel == null:
		return
	var half: Vector2 = _wheel.custom_minimum_size * 0.5
	_wheel.position = size * 0.5 - half
	_wheel.size = _wheel.custom_minimum_size
	var center: Vector2 = _wheel.size * 0.5
	_center_label.position = center - Vector2(68.0, 18.0)
	_center_label.size = Vector2(136.0, 36.0)
	for index: int in _slice_labels.size():
		var angle: float = _slice_angle(index)
		var pos: Vector2 = center + Vector2(sin(angle), -cos(angle)) * LABEL_RADIUS
		_slice_labels[index].position = pos - Vector2(74.0, 18.0)
		_slice_labels[index].size = Vector2(148.0, 36.0)


func is_open() -> bool:
	return _open


func is_blocked() -> bool:
	return _blocked


func set_blocked(blocked: bool) -> void:
	_blocked = blocked
	if blocked and _open:
		close(false)


func get_selected_kind() -> int:
	return _selected


func open() -> void:
	if _blocked or _open:
		return
	_open = true
	_selected = -1
	_virtual_vec = Vector2.ZERO
	_wheel.visible = true
	_refresh_visuals()


func close(commit: bool) -> void:
	if not _open:
		return
	var chosen: int = _selected
	_open = false
	_wheel.visible = false
	_selected = -1
	_virtual_vec = Vector2.ZERO
	if commit and chosen >= 0 and chosen < SLICE_COUNT:
		ping_chosen.emit(chosen)
	else:
		cancelled.emit()


## Maps a 2D direction (mouse offset or gamepad stick) to 0..5 clockwise from up.
## Returns -1 inside the deadzone.
func select_from_vector(vec: Vector2) -> int:
	if vec.length() < DEADZONE:
		_selected = -1
	else:
		# 0 = up (0, -1), increasing clockwise.
		var angle: float = fposmod(atan2(vec.x, -vec.y) + PI / float(SLICE_COUNT), TAU)
		_selected = int(floor(angle / (TAU / float(SLICE_COUNT)))) % SLICE_COUNT
	_refresh_visuals()
	return _selected


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ping_wheel") and not event.is_echo():
		if not _blocked and not _open:
			open()
		return
	if not _open:
		return
	if event.is_action_pressed(&"ui_cancel"):
		close(false)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_released(&"ping_wheel"):
		close(true)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion:
		var motion: InputEventMouseMotion = event as InputEventMouseMotion
		_virtual_vec = (_virtual_vec + motion.relative * MOUSE_GAIN).limit_length(1.0)
		select_from_vector(_virtual_vec)
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if not _open:
		return
	var left: Vector2 = Input.get_vector(
			&"move_left", &"move_right", &"move_forward", &"move_back", 0.0)
	var right: Vector2 = Input.get_vector(
			&"camera_left", &"camera_right", &"camera_up", &"camera_down", 0.0)
	var stick: Vector2 = right if right.length() >= left.length() else left
	if stick.length() >= DEADZONE:
		_virtual_vec = stick
		select_from_vector(stick)


func _refresh_visuals() -> void:
	if _center_label == null:
		return
	_center_label.text = WorldPing.label_for(_selected) if _selected >= 0 else "Cancelar"
	for index: int in _slice_labels.size():
		var active: bool = index == _selected
		_slice_labels[index].modulate = HudTheme.AMBER if active else HudTheme.CREAM
	_wheel.queue_redraw()


func _draw_wheel() -> void:
	var center: Vector2 = _wheel.size * 0.5
	var step: float = TAU / float(SLICE_COUNT)
	for index: int in SLICE_COUNT:
		var start_a: float = _slice_angle(index) - PI * 0.5 - step * 0.5
		var end_a: float = start_a + step
		var active: bool = index == _selected
		var fill: Color = Color(HudTheme.AMBER, 0.42) if active else Color(HudTheme.PANEL_BG, 0.80)
		_draw_sector(center, INNER_RADIUS, WHEEL_RADIUS, start_a, end_a, fill)
	_wheel.draw_arc(center, WHEEL_RADIUS, 0.0, TAU, 48, HudTheme.AMBER, 3.0)
	_wheel.draw_circle(center, INNER_RADIUS, Color(HudTheme.INK, 0.82))
	_wheel.draw_arc(center, INNER_RADIUS, 0.0, TAU, 32, HudTheme.CREAM, 2.0)


func _draw_sector(center: Vector2, r_in: float, r_out: float,
		a0: float, a1: float, color: Color) -> void:
	var steps: int = 8
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in steps + 1:
		var a: float = lerpf(a0, a1, float(i) / float(steps))
		points.append(center + Vector2(cos(a), sin(a)) * r_out)
	for i: int in range(steps, -1, -1):
		var a: float = lerpf(a0, a1, float(i) / float(steps))
		points.append(center + Vector2(cos(a), sin(a)) * r_in)
	_wheel.draw_colored_polygon(points, color)


static func _slice_angle(index: int) -> float:
	return float(index) * (TAU / float(SLICE_COUNT))
