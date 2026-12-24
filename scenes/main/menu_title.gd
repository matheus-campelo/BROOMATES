class_name MenuTitle
extends Control
## BROOMMATES drawn letter by letter: each one drops in, then rides a slow wave.
## The two O's wear the hats of the first two apprentices.

const TEXT: String = "BROOMMATES"
const HAT_SLOTS: Dictionary[int, int] = {2: 0, 3: 1}
const FONT_SIZE: int = 128
const LETTER_GAP: float = 2.0
const DROP_SEC: float = 0.75
const STAGGER_SEC: float = 0.06
const START_SEC: float = 0.35

var _time: float = 0.0
var _font: Font = HudTheme.display_font()


func _ready() -> void:
	var width: float = 0.0
	for letter: String in TEXT:
		width += _width_of(letter) + LETTER_GAP
	custom_minimum_size = Vector2(width, FONT_SIZE * 1.45)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


## Outlines first, for all letters: a later letter's outline would cut into the
## one before it.
func _draw() -> void:
	for outline: bool in [true, false]:
		var x: float = 0.0
		for index: int in TEXT.length():
			var width: float = _width_of(TEXT[index])
			_draw_letter(index, x + width * 0.5, width, outline)
			x += width + LETTER_GAP
	draw_set_transform(Vector2.ZERO)


func _draw_letter(index: int, center_x: float, width: float, outline: bool) -> void:
	var age: float = clampf((_time - START_SEC - index * STAGGER_SEC) / DROP_SEC, 0.0, 1.0)
	if age <= 0.0:
		return
	var drop: float = (1.0 - ease(age, 0.25)) * -260.0 + sin(age * PI) * 18.0
	var wave: float = sin(_time * 1.7 - index * 0.55)
	draw_set_transform(Vector2(center_x, size.y - 34.0 + drop + wave * 4.0), wave * 0.025)
	var origin: Vector2 = Vector2(-width * 0.5, 0.0)
	if outline:
		draw_string_outline(_font, origin + Vector2(0.0, 7.0), TEXT[index],
				HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, 26, HudTheme.INK)
	else:
		draw_string(_font, origin, TEXT[index], HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE,
				HudTheme.AMBER)
	if HAT_SLOTS.has(index):
		_draw_hat(WizardPalette.variant_color(HAT_SLOTS[index]), width, outline)


func _draw_hat(color: Color, letter_width: float, outline: bool) -> void:
	var unit: float = letter_width * 0.5
	var top: float = -FONT_SIZE * 0.72
	var cone: PackedVector2Array = [
		Vector2(-0.62, 0.0), Vector2(-0.36, -0.62), Vector2(-0.12, -1.02),
		Vector2(0.24, -1.26), Vector2(0.66, -1.16), Vector2(0.40, -0.92),
		Vector2(0.44, -0.55), Vector2(0.62, 0.0),
	]
	for point: int in cone.size():
		cone[point] = cone[point] * unit + Vector2(0.0, top)
	var brim: PackedVector2Array = []
	for step: int in 24:
		var turn: float = step * TAU / 24.0
		brim.append(Vector2(cos(turn) * 0.94, sin(turn) * 0.2) * unit + Vector2(0.0, top))
	if outline:
		for shape: PackedVector2Array in [cone, brim]:
			for grown: PackedVector2Array in Geometry2D.offset_polygon(shape, 9.0, Geometry2D.JOIN_ROUND):
				_fill(grown, HudTheme.INK)
		return
	_fill(brim, color.darkened(0.12))
	_fill(cone, color)
	var band: PackedVector2Array = [
		cone[0], cone[0].lerp(cone[1], 0.34), cone[7].lerp(cone[6], 0.34), cone[7]]
	_fill(band, HudTheme.CREAM)


## Filled polygons have jagged edges; a thin smoothed line over them hides it.
func _fill(shape: PackedVector2Array, color: Color) -> void:
	draw_colored_polygon(shape, color)
	var edge: PackedVector2Array = shape.duplicate()
	edge.append(shape[0])
	draw_polyline(edge, color, 2.0, true)


func _width_of(letter: String) -> float:
	return _font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
