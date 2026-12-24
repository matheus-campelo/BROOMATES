class_name JuicyButton
extends Button
## Menu button: pointing at it focuses it, so mouse, keyboard and gamepad share
## one highlight, and it leans out and springs when pressed.

const LEAN_SCALE: float = 1.05
const ANSWER_SEC: float = 1.2

## Where the button leans out from: 0.0 is its left edge, 0.5 its middle.
@export_range(0.0, 1.0) var lean_from: float = 0.0

var _spring: Tween = null
var _answer: Tween = null
var _own_text: String = ""


func _ready() -> void:
	theme_type_variation = HudTheme.BIG_BUTTON
	resized.connect(_keep_pivot)
	mouse_entered.connect(_on_pointed_at)
	focus_entered.connect(_spring_to.bind(LEAN_SCALE))
	focus_exited.connect(_spring_to.bind(1.0))
	button_down.connect(_spring_to.bind(0.95))
	button_up.connect(_spring_to.bind(LEAN_SCALE))
	_keep_pivot()


## Godot lights a focused button even when it is disabled, so one that cannot be
## pressed cannot be focused either.
func set_usable(usable: bool) -> void:
	disabled = not usable
	focus_mode = Control.FOCUS_ALL if usable else Control.FOCUS_NONE


func sound_through(audio: AudioManagerNode) -> void:
	focus_entered.connect(audio.play_ui.bind(&"ui_click", 0.35, 1.25))
	pressed.connect(audio.play_ui.bind(&"ui_confirm"))


## Says something on the button itself for a moment, then shows its text again.
func answer(words: String) -> void:
	if is_answering():
		_answer.kill()
	else:
		_own_text = text
	text = words
	_answer = create_tween()
	_answer.tween_callback(set_text.bind(_own_text)).set_delay(ANSWER_SEC)


func is_answering() -> bool:
	return _answer != null and _answer.is_running()


func pop_in() -> void:
	scale = Vector2.ONE * 0.6
	_spring_to(1.0)


func _on_pointed_at() -> void:
	if not disabled:
		grab_focus()


func _keep_pivot() -> void:
	pivot_offset = Vector2(size.x * lean_from, size.y * 0.5)


func _spring_to(target: float) -> void:
	if _spring != null:
		_spring.kill()
	_spring = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_spring.tween_property(self, ^"scale", Vector2.ONE * target, 0.18)
