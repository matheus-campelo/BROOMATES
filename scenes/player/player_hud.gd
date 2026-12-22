class_name PlayerHud
extends CanvasLayer
## HUD minimo do mago (sem menus em tela cheia durante a acao, GDD §1.3 e §7).
##
## Exibe apenas reticulo discreto, barra de estamina (oculta quando cheia)
## e barra fina de carga de arremesso.

const RETICLE_IDLE_COLOR: Color = Color(1.0, 1.0, 1.0, 0.55)
const RETICLE_ACTIVE_COLOR: Color = Color(1.0, 0.9, 0.45, 0.95)

@onready var _reticle: ColorRect = $RootControl/Reticle
@onready var _stamina_bar: ProgressBar = $RootControl/StaminaBar
@onready var _throw_bar: ProgressBar = $RootControl/ThrowBar


func _ready() -> void:
	if _throw_bar != null:
		_throw_bar.visible = false
	if _stamina_bar != null:
		_stamina_bar.visible = false
	if _reticle != null:
		_reticle.color = RETICLE_IDLE_COLOR


func set_stamina(current: float, max_value: float) -> void:
	if _stamina_bar == null:
		return
	_stamina_bar.max_value = max_value
	_stamina_bar.value = current
	_stamina_bar.visible = current < (max_value - 0.5)


func set_throw_charge(ratio: float, charging: bool) -> void:
	if _throw_bar == null:
		return
	_throw_bar.visible = charging
	_throw_bar.value = clampf(ratio, 0.0, 1.0) * 100.0


func set_interact_hint(has_target: bool) -> void:
	if _reticle == null:
		return
	_reticle.color = RETICLE_ACTIVE_COLOR if has_target else RETICLE_IDLE_COLOR
	var target_scale: Vector2 = Vector2(1.45, 1.45) if has_target else Vector2.ONE
	_reticle.scale = target_scale
