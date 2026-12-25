class_name SignalBubble
extends Control
## What one player says with a signal, in their colour. SignalMarks puts it on the screen.
##
## Tree: SignalBubble (Control, the middle of the plate, signal_bubble.tscn)
##       '- Plate (PanelContainer) > Row > Icon, Words (VBoxContainer) > Speaker, Title

const OVER_HEAD_SEC: float = 3.6
## Whoever has to look for a place needs longer.
const AT_PLACE_SEC: float = 6.0
const OVER_NAME_M: float = 0.24
const OVER_PARACHUTE_M: float = 4.2
const TAIL_HALF_WIDTH: float = 15.0

var _wizard: CharacterBody3D = null
var _place: Vector3 = Vector3.INF
var _tint: Color = HudTheme.CREAM
var _tip: Vector2 = Vector2.ZERO
var _tween: Tween = null
var _box: StyleBoxFlat = HudTheme.label_panel_style()

@onready var _plate: PanelContainer = $Plate
@onready var _icon: TextureRect = $Plate/Row/Icon
@onready var _speaker: Label = $Plate/Row/Words/Speaker
@onready var _title: Label = $Plate/Row/Words/Title


func _ready() -> void:
	theme = HudTheme.build()
	_box.bg_color.a = 0.92
	_box.set_border_width_all(3)
	_plate.add_theme_stylebox_override(&"panel", _box)


## An endless place is none: the bubble goes along over the wizard's head.
func pop_up(wizard: CharacterBody3D, said: SignalData, place: Vector3) -> void:
	_wizard = wizard
	_place = place
	var friend: RemoteWizard = wizard as RemoteWizard
	_tint = (friend.color() if friend != null else WizardPalette.variant_color(
			(wizard as WizardPlayer).color_variant)).lightened(0.4)
	_speaker.visible = friend != null
	if friend != null:
		_speaker.text = friend.title()
	_speaker.add_theme_color_override(&"font_color", _tint)
	_box.border_color = _tint
	_icon.texture = said.icon
	_title.text = said.title
	visible = true
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, ^"scale", Vector2.ONE, 0.5).from(Vector2.ONE * 0.2).set_trans(
			Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_tween.tween_interval(AT_PLACE_SEC if place.is_finite() else OVER_HEAD_SEC)
	_tween.tween_property(self, ^"scale", Vector2.ONE * 0.05, 0.16)
	_tween.tween_callback(hide)


func get_place() -> Vector3:
	if _place.is_finite():
		return _place
	if HatParachute.of(_wizard).is_open():
		return _wizard.global_position + Vector3.UP * OVER_PARACHUTE_M
	return (_wizard.get_node(^"NameLabel") as Label3D).global_position + Vector3.UP * OVER_NAME_M


func get_half_size() -> Vector2:
	return _plate.get_combined_minimum_size() * 0.5


func stand(middle: Vector2, tip: Vector2) -> void:
	position = middle
	_tip = tip - middle
	_plate.size = Vector2.ZERO  # no bigger than its words, which may have changed
	_plate.position = -get_half_size()
	queue_redraw()


## Its tail, from under the plate.
func _draw() -> void:
	var half: Vector2 = get_half_size()
	var way: Vector2 = _tip.normalized()
	var from: Vector2 = way * (minf(half.x / maxf(absf(way.x), 0.001),
			half.y / maxf(absf(way.y), 0.001)) - 2.0)
	var side: Vector2 = way.orthogonal() * TAIL_HALF_WIDTH
	draw_colored_polygon([from - side, _tip, from + side], _box.bg_color)
	draw_polyline([from - side, _tip, from + side], _tint, 3.0, true)
