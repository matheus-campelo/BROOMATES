class_name VoiceGlyph
extends Control
## A microphone drawn in code that fills up with the voice going through it.

## Loudness (RMS) that fills it: the peaks of a voice after the automatic gain.
const FULL_RMS: float = 0.3

var _tint: Color = HudTheme.CREAM
var _crossed: bool = false
var _filled: float = 0.0


func show_voice(rms: float, tint: Color, crossed: bool = false) -> void:
	_filled = maxf(clampf(rms / FULL_RMS, 0.0, 1.0), _filled - 0.06)
	_tint = tint
	_crossed = crossed
	queue_redraw()


func _draw() -> void:
	var unit: float = size.y / 24.0
	var middle: float = size.x * 0.5
	var body: Rect2 = Rect2(middle - 4.0 * unit, 1.0 * unit, 8.0 * unit, 14.0 * unit)
	_draw_capsule(body, Color(_tint, 0.25))
	var sound: Rect2 = body.grow_side(SIDE_TOP, -body.size.y * (1.0 - _filled))
	if sound.size.y > unit:
		_draw_capsule(sound, _tint)
	draw_arc(Vector2(middle, 10.5 * unit), 7.0 * unit, 0.0, PI, 20, _tint, 2.0 * unit, true)
	draw_line(Vector2(middle, 17.5 * unit), Vector2(middle, 22.0 * unit), _tint, 2.0 * unit)
	draw_line(Vector2(middle - 4.0 * unit, 22.0 * unit), Vector2(middle + 4.0 * unit, 22.0 * unit),
			_tint, 2.0 * unit)
	if _crossed:
		var from: Vector2 = Vector2(middle - 9.0 * unit, 3.0 * unit)
		var to: Vector2 = Vector2(middle + 9.0 * unit, 21.0 * unit)
		draw_line(from, to, HudTheme.INK, 5.0 * unit, true)
		draw_line(from, to, HudTheme.CORAL, 2.5 * unit, true)


func _draw_capsule(area: Rect2, color: Color) -> void:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(ceili(area.size.x * 0.5))
	draw_style_box(box, area)
