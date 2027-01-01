class_name MenuStatus
extends Label
## The menu's message line: what is going on, or why a room ended or never
## opened. Shakes the column it is in when something went wrong.

const REASONS: Dictionary[StringName, String] = {
	NetworkManagerNode.ERROR_CANNOT_HOST: "Já existe uma sala aberta neste computador.",
	NetworkManagerNode.ERROR_BAD_ADDRESS: "Endereço inválido. Exemplo: 192.168.0.10",
	NetworkManagerNode.ERROR_UNREACHABLE: "Essa sala não respondeu.",
	NetworkManagerNode.ERROR_ROOM_FULL: "Essa sala já está cheia.",
	NetworkManagerNode.ERROR_WRONG_VERSION: "A sala usa a versão %s do jogo, e a sua é a %s.",
	NetworkManagerNode.ERROR_HOST_LEFT: "O anfitrião fechou a sala.",
	NetworkManagerNode.ERROR_CONNECTION_LOST: "A conexão com o anfitrião caiu.",
	NetworkManagerNode.ERROR_NETWORK_LOST: "Este computador ficou sem rede.",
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
func explain(net: NetworkManagerNode, audio: AudioManagerNode) -> void:
	if not REASONS.has(net.last_error):
		return
	var reason: String = REASONS[net.last_error]
	if net.last_error == NetworkManagerNode.ERROR_WRONG_VERSION:
		reason = tr(reason) % [net.door.host_version, net.door.version]
	elif net.last_error == NetworkManagerNode.ERROR_CANNOT_HOST and net.transport.uses_invites():
		reason = STEAM_LOST
	say(reason, HudTheme.CORAL)
	audio.play_ui(&"ui_denied")
	if _shake != null:
		_shake.kill()
	_shake = create_tween()
	for offset: float in [-16.0, 13.0, -9.0, 5.0, 0.0]:
		_shake.tween_property(_column, ^"position:x", _column_x + offset, 0.05)
