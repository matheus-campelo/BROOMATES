class_name SignalToken
extends Control
## One choice of the SignalWheel: a round plate with its icon and what it says.
##
## Tree: SignalToken (Control, the size of a point, signal_token.tscn)
##       '- Icon (TextureRect), Title (Label)

const RADIUS: float = 50.0
const LIT_SCALE: float = 1.2
const LIGHT_SEC: float = 0.14

var _is_lit: bool = false
var _tween: Tween = null

@onready var _icon: TextureRect = $Icon
@onready var _title: Label = $Title


func show_choice(choice: SignalData) -> void:
	_icon.texture = choice.icon
	_title.text = choice.title


func set_lit(lit: bool) -> void:
	if lit == _is_lit:
		return
	_is_lit = lit
	_title.add_theme_color_override(&"font_color", HudTheme.AMBER if lit else HudTheme.CREAM)
	z_index = int(lit)
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, ^"scale", Vector2.ONE * (LIT_SCALE if lit else 1.0),
			LIGHT_SEC).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	queue_redraw()


func _draw() -> void:
	draw_circle(Vector2.ZERO, RADIUS, HudTheme.AMBER if _is_lit
			else Color(HudTheme.PANEL_BG, 0.92), true, -1.0, true)
	draw_circle(Vector2.ZERO, RADIUS, HudTheme.CREAM if _is_lit
			else Color(HudTheme.AMBER, 0.75), false, 3.0, true)
