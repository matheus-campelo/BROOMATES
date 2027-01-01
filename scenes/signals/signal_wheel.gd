class_name SignalWheel
extends Control
## The wheel of ping_wheel (CONTRACTS 2.4). Held, it is one gesture: open, point, let go.
## Tapped, it stays open for whoever cannot hold and point at once. The match goes on
## behind it: only the camera waits, because the mouse and the right stick point here.
##
## Tree: SignalWheel (Control, signal_wheel.tscn)
##       |- Tokens (Control) > one SignalToken for each choice
##       '- Hub (VBoxContainer) > Title, Hint (Label)

signal opened
signal chosen(index: int)

const TOKEN_SCENE: PackedScene = preload("res://scenes/signals/signal_token.tscn")
const TOKENS_AT: float = 248.0
const HUB_RADIUS: float = 118.0
const RIM_RADIUS: float = 366.0
const OPEN_SEC: float = 0.24
const CLOSE_SEC: float = 0.1
## Let go sooner than this, it was a tap. Even with something picked: the stick that is
## clicked may still be turning the camera, and nobody has read the wheel yet.
const TAP_SEC: float = 0.2
## Pixels of mouse from the middle to as far as the pointer goes, and to where it starts
## to pick. The stick covers the same way.
const REACH_PX: float = 120.0
const PICK_PX: float = 42.0
const NOTHING: int = -1
const REST_TITLE: String = "Sinais"
## What to do next, with the keyboard and with the gamepad.
const WHILE_HELD: Array[String] = ["Aponte e solte\n[{ping_wheel}] para enviar",
		"Incline o direcional\ndireito e solte"]
const AFTER_TAP: Array[String] = ["Aponte e clique\n[{ui_cancel}] fecha",
		"[{ui_accept}] envia\n[{ui_cancel}] fecha"]

var _wizard: WizardPlayer = null
var _keys: PlayerInput = null
var _camera_rig: ThirdPersonCamera = null
var _tokens: Array[SignalToken] = []
var _titles: Array[String] = []
var _is_open: bool = false
var _was_tapped: bool = false
var _open_sec: float = 0.0
var _pointer: Vector2 = Vector2.ZERO
var _picked: int = NOTHING
var _tween: Tween = null
## 0 is shut and 1 is open.
var _spread: float = 0.0: set = _set_spread

@onready var _audio: AudioManagerNode = get_node(^"/root/AudioManager")
@onready var _token_root: Control = $Tokens
@onready var _hub: Control = $Hub
@onready var _title: Label = $Hub/Title
@onready var _hint: Label = $Hub/Hint


func _ready() -> void:
	InputGlyphs.live.changed.connect(_write)
	theme = HudTheme.build()
	visible = false


func setup(wizard: WizardPlayer, choices: Array[SignalData]) -> void:
	_wizard = wizard
	_keys = wizard.get_node(^"PlayerInput") as PlayerInput
	_camera_rig = wizard.get_node(^"CameraRig") as ThirdPersonCamera
	for choice: SignalData in choices:
		var token: SignalToken = TOKEN_SCENE.instantiate() as SignalToken
		_token_root.add_child(token)
		token.show_choice(choice)
		_tokens.append(token)
		_titles.append(choice.title)


func is_open() -> bool:
	return _is_open


## SignalWheel.NOTHING or the number of a choice.
func get_picked() -> int:
	return _picked


func _physics_process(delta: float) -> void:
	if not _is_open:
		if _keys.ping_just_pressed and not _wizard.air.is_gliding:
			_open()
		return
	_open_sec += delta
	if _wizard.air.is_gliding or not _keys.is_local_enabled():
		_close()
		return
	_point(_keys.consume_mouse_look(), _keys.look_vector)
	if _keys.ping_just_pressed:
		_send()
	elif not _was_tapped and not _keys.ping_held:
		if _open_sec < TAP_SEC:
			_was_tapped = true
			_write()
		else:
			_send()


## Before the game hears of it: what sends or shuts the wheel must do nothing else.
func _input(event: InputEvent) -> void:
	if not _is_open:
		return
	var click: InputEventMouseButton = event as InputEventMouseButton
	# Space is ui_accept too, and here it is still the wizard's jump.
	var sends: bool = (click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT
			or event is InputEventJoypadButton and event.is_action_pressed(&"ui_accept"))
	if not sends and not event.is_action_pressed(&"ui_cancel"):
		return
	InputGlyphs.live.observe(event, _keys.analog_deadzone)
	get_viewport().set_input_as_handled()
	_keys.gate.skip_click(_keys)
	if sends:
		_send()
	else:
		_close()


func _open() -> void:
	_is_open = true
	_was_tapped = false
	_open_sec = 0.0
	_pointer = Vector2.ZERO
	_pick(NOTHING)
	_camera_rig.bind_input(null)
	_keys.consume_mouse_look()
	visible = true
	_unfold(1.0, OPEN_SEC, Tween.TRANS_BACK)
	_audio.play_ui(&"ui_click", 0.6, 1.1)
	opened.emit()


func _close() -> void:
	_is_open = false
	_keys.consume_mouse_look()
	_camera_rig.bind_input(_keys)
	_unfold(0.0, CLOSE_SEC, Tween.TRANS_SINE)
	_tween.tween_callback(hide)


func _send() -> void:
	if _picked != NOTHING:
		chosen.emit(_picked)
	_close()


## The mouse can go back to the middle and pick nothing. A stick always springs back
## there, so what it picked stays picked.
func _point(mouse: Vector2, stick: Vector2) -> void:
	if stick.length() * REACH_PX >= PICK_PX:
		_pointer = stick * REACH_PX
	elif mouse != Vector2.ZERO:
		_pointer = (_pointer + mouse).limit_length(REACH_PX)
	else:
		return
	if _pointer.length() < PICK_PX:
		_pick(NOTHING)
		return
	var turn: float = Vector2.UP.angle_to(_pointer) / TAU
	_pick(posmod(roundi(turn * _tokens.size()), _tokens.size()))


func _pick(index: int) -> void:
	if index != _picked and index != NOTHING:
		_audio.play_ui(&"ui_click", 0.35, 1.5)
	_picked = index
	for number: int in _tokens.size():
		_tokens[number].set_lit(number == index)
	_write()
	queue_redraw()


func _write() -> void:
	_title.text = REST_TITLE if _picked == NOTHING else _titles[_picked]
	_title.add_theme_color_override(&"font_color",
			HudTheme.CREAM if _picked == NOTHING else HudTheme.AMBER)
	var hints: Array[String] = AFTER_TAP if _was_tapped else WHILE_HELD
	_hint.text = InputGlyphs.live.text(tr(hints[int(InputGlyphs.live.on_pad())]))


func _unfold(spread: float, seconds: float, curve: Tween.TransitionType) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, ^"_spread", spread, seconds).set_trans(curve).set_ease(
			Tween.EASE_OUT)


func _set_spread(spread: float) -> void:
	_spread = spread
	modulate.a = clampf(spread, 0.0, 1.0)
	_token_root.modulate.a = smoothstep(0.73, 1.0, spread)
	for number: int in _tokens.size():
		_tokens[number].position = Vector2.UP.rotated(
				TAU * number / _tokens.size()) * TOKENS_AT * spread
	queue_redraw()


func _draw() -> void:
	var middle: Vector2 = size * 0.5
	var rim: float = RIM_RADIUS * _spread
	draw_circle(middle, rim, Color(HudTheme.INK, 0.82), true, -1.0, true)
	var slice: float = TAU / _tokens.size()
	for index: int in _tokens.size():
		var angle: float = slice * index - PI * 0.5
		var lit: bool = index == _picked
		draw_arc(middle, rim, angle - slice * 0.46, angle + slice * 0.46, 24,
				HudTheme.AMBER if lit else Color(HudTheme.CREAM, 0.55), 10.0 if lit else 3.0, true)
	if _picked != NOTHING:
		var wedge: PackedVector2Array = []
		for step: int in 13:
			wedge.append(middle + Vector2.UP.rotated(
					slice * (_picked - 0.5 + step / 12.0)) * rim)
		wedge.append(middle)
		draw_colored_polygon(wedge, Color(HudTheme.AMBER, 0.26))
	draw_circle(middle, HUB_RADIUS, Color(HudTheme.PANEL_BG, 0.94), true, -1.0, true)
	draw_circle(middle, HUB_RADIUS, HudTheme.AMBER, false, 4.0, true)
