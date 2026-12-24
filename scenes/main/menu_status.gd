class_name MenuStatus
extends Label
## The menu's message line: what is going on, or why a room ended or never
## opened. Shakes the column it is in when something went wrong.

const REASONS: Dictionary[StringName, String] = {
	NetworkManagerNode.ERROR_CANNOT_HOST: "Já existe uma sala aberta neste computador.",
	NetworkManagerNode.ERROR_BAD_ADDRESS: "Endereço inválido. Exemplo: 192.168.0.10",
	NetworkManagerNode.ERROR_UNREACHABLE: "Essa sala não respondeu.",
	NetworkManagerNode.ERROR_ROOM_FULL: "Essa sala já está cheia.",
	NetworkManagerNode.ERROR_HOST_LEFT: "O anfitrião fechou a sala.",
}
const STEAM_LOST: String = "A Steam está sem conexão."

var _shake: Tween = null

@onready var _column: Control = get_parent()
@onready var _column_x: float = _column.position.x


func _ready() -> void:
	add_theme_stylebox_override(&"normal", HudTheme.label_panel_style())


func say(message: String, color: Color = HudTheme.CREAM) -> void:
	text = message
	# Transparent, not hidden: hiding it would move every button below.
	modulate.a = 0.0 if message.is_empty() else 1.0
	add_theme_color_override(&"font_color", color)


## Says nothing when the player left because they wanted to.
func explain(error: StringName, by_invite: bool, audio: AudioDirector) -> void:
	if not REASONS.has(error):
		return
	var steam_lost: bool = by_invite and error == NetworkManagerNode.ERROR_CANNOT_HOST
	say(STEAM_LOST if steam_lost else REASONS[error], HudTheme.CORAL)
	audio.play_ui(&"ui_denied")
	if _shake != null:
		_shake.kill()
	_shake = create_tween()
	for offset: float in [-16.0, 13.0, -9.0, 5.0, 0.0]:
		_shake.tween_property(_column, ^"position:x", _column_x + offset, 0.05)
