class_name JuicyButton
extends Button
## Menu button: pointing at it focuses it, so mouse, keyboard and gamepad share
## one highlight, and it leans out and springs when pressed.

const LEAN_SCALE: float = 1.05

var _spring: Tween = null


func _ready() -> void:
	theme_type_variation = HudTheme.BIG_BUTTON
	resized.connect(_keep_pivot)
	mouse_entered.connect(grab_focus)
	focus_entered.connect(_spring_to.bind(LEAN_SCALE))
	focus_exited.connect(_spring_to.bind(1.0))
	button_down.connect(_spring_to.bind(0.95))
	button_up.connect(_spring_to.bind(LEAN_SCALE))
	_keep_pivot()


func _keep_pivot() -> void:
	pivot_offset = Vector2(0.0, size.y * 0.5)


func _spring_to(target: float) -> void:
	if _spring != null:
		_spring.kill()
	_spring = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_spring.tween_property(self, ^"scale", Vector2.ONE * target, 0.18)
