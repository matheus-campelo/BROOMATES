class_name InputGlyphs
extends RefCounted
## Only the local display knows which device to name. Keep action names in prompts
## until display time: a sale, a rescue or a denial may outlive a device change.

signal changed

const BUTTONS: Dictionary[JoyButton, String] = {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_BACK: "Back", JOY_BUTTON_START: "Start", JOY_BUTTON_GUIDE: "Guia",
	JOY_BUTTON_LEFT_STICK: "LS", JOY_BUTTON_RIGHT_STICK: "RS",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_DPAD_UP: "↑", JOY_BUTTON_DPAD_DOWN: "↓",
	JOY_BUTTON_DPAD_LEFT: "←", JOY_BUTTON_DPAD_RIGHT: "→",
}
const KEYS: Dictionary[Key, String] = {
	KEY_UP: "↑", KEY_DOWN: "↓", KEY_LEFT: "←", KEY_RIGHT: "→", KEY_ESCAPE: "Esc",
	KEY_SPACE: "Espaço", KEY_COMMA: ",", KEY_PERIOD: ".", KEY_SLASH: "/",
}

static var live: InputGlyphs = InputGlyphs.new()
var _pad: Array[bool] = [false, false]
var _names: Dictionary[String, String] = {}


func observe(event: InputEvent, deadzone: float = 0.18, split: bool = false) -> void:
	var on_pad: bool = event is InputEventJoypadButton or event is InputEventJoypadMotion
	var player: int = event.device if on_pad else 0
	if event is InputEventJoypadMotion:
		if absf((event as InputEventJoypadMotion).axis_value) <= deadzone:
			return
	elif event is InputEventMouseMotion:
		if (event as InputEventMouseMotion).relative.is_zero_approx():
			return
	elif not event.is_pressed() or event.is_echo():
		return
	elif event is InputEventKey:
		if split and _belongs_to_second(event):
			player = 1
	elif not on_pad and not event is InputEventMouseButton:
		return
	if player < 0 or player >= _pad.size() or _pad[player] == on_pad:
		return
	_pad[player] = on_pad
	_names.clear()
	changed.emit()


func _belongs_to_second(event: InputEvent) -> bool:
	for action: StringName in InputMap.get_actions():
		if action.begins_with("p2_") and event.is_action(action):
			return true
	return false


func on_pad() -> bool:
	return _pad[0]


func text(template: String) -> String:
	var start: int = template.find("{")
	var result: String = ""
	var from: int = 0
	while start >= 0:
		var end: int = template.find("}", start)
		if end < 0:
			break
		result += template.substr(from, start - from) + glyph(template.substr(start + 1, end - start - 1))
		from = end + 1
		start = template.find("{", from)
	return result + template.substr(from)


func glyph(action: String) -> String:
	if not _names.has(action):
		_names[action] = _binding(action, _pad[int(action.begins_with("p2_"))])
	return String(TranslationServer.translate(_names[action]))


func _binding(action: StringName, pad: bool) -> String:
	# throw_use has both F and a click. Prefer a key where there is one.
	var mouse: String = "?"
	for event: InputEvent in InputMap.action_get_events(action):
		if pad and event is InputEventJoypadButton:
			return BUTTONS.get((event as InputEventJoypadButton).button_index, event.as_text())
		if pad and event is InputEventJoypadMotion:
			return _axis(event as InputEventJoypadMotion)
		if not pad and event is InputEventKey:
			var key: InputEventKey = event as InputEventKey
			var code: Key = key.keycode
			# X11 can translate the comma into KP Period. Translate letters for
			# alternate layouts, but keep punctuation and special keys as bound.
			if code == KEY_NONE and key.physical_keycode >= KEY_A and key.physical_keycode <= KEY_Z \
					and DisplayServer.get_name() != "headless":
				code = DisplayServer.keyboard_get_keycode_from_physical(key.physical_keycode)
			if code == KEY_NONE:
				code = key.physical_keycode
			return KEYS.get(code, OS.get_keycode_string(code))
		if not pad and event is InputEventMouseButton:
			match (event as InputEventMouseButton).button_index:
				MOUSE_BUTTON_LEFT: mouse = "Clique"
				MOUSE_BUTTON_RIGHT: mouse = "Clique direito"
				_: mouse = event.as_text()
	return mouse


func _axis(motion: InputEventJoypadMotion) -> String:
	match motion.axis:
		JOY_AXIS_TRIGGER_LEFT: return "LT"
		JOY_AXIS_TRIGGER_RIGHT: return "RT"
	var stick: String = "LS" if motion.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y] else "RS"
	if motion.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_RIGHT_X]:
		return stick + ("←" if motion.axis_value < 0.0 else "→")
	return stick + ("↑" if motion.axis_value < 0.0 else "↓")
