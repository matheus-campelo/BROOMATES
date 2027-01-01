class_name PlayerHud
extends CanvasLayer
## HUD minimo do mago (GDD §1.3 e §7): reticulo, estamina, arremesso,
## prompt, objetivo e titulo (so na abertura), sob HudTheme. Widgets de
## voo vivem em HudFlightWidgets. Aqui so apresenta (sem ler Input);
## criados em codigo, sem editar wizard_player.tscn.

const RETICLE_IDLE_COLOR: Color = Color(1.0, 1.0, 1.0, 0.55)
const RETICLE_ACTIVE_COLOR: Color = Color(1.0, 0.9, 0.45, 0.95)
const PROMPT_MAIN_COLOR: Color = Color(1.0, 0.98, 0.9, 1.0)
const DENIED_COLOR: Color = HudFlightWidgets.DENIED_COLOR
const NEWS_SEC: float = 3.0
const TITLE_HOLD_SEC: float = 4.0  # titulo so na abertura, fora do gameplay
const TITLE_FADE_SEC: float = 0.8
## Espelha Broom.LandingState via HudFlightWidgets (ordem travada).
const LANDING_AIRBORNE: int = HudFlightWidgets.LANDING_AIRBORNE
const LANDING_APPROACH: int = HudFlightWidgets.LANDING_APPROACH
const LANDING_READY: int = HudFlightWidgets.LANDING_READY
const LANDING_ANCHORED: int = HudFlightWidgets.LANDING_ANCHORED

var _prompt_label: Label = null
var _prompt_main: String = ""
var _prompt_sub: String = ""
var _title_label: Label = null
var _objective_label: Label = null
var _title_age_sec: float = 0.0
var _flight: HudFlightWidgets = HudFlightWidgets.new()
# Made in _ready, with the tree: a node made before that has no owner, and a HUD that is
# freed before it enters the tree would leave it behind.
var _darkness: ColorRect = null

@onready var _reticle: ColorRect = $RootControl/Reticle
@onready var _stamina_bar: ProgressBar = $RootControl/StaminaBar
@onready var _throw_bar: ProgressBar = $RootControl/ThrowBar


func _ready() -> void:
	if _throw_bar != null:
		_throw_bar.visible = false
	if _stamina_bar != null:
		_stamina_bar.visible = false
		# Violeta: nao confundir com o teal do turbo (tema padrao).
		_stamina_bar.add_theme_stylebox_override(&"fill",
				HudTheme.bar_style(HudTheme.STAMINA_FILL))
	if _reticle != null:
		_reticle.color = RETICLE_IDLE_COLOR
	var root_control: Control = $RootControl as Control
	if root_control == null:
		return
	root_control.theme = HudTheme.build()
	_darkness = ColorRect.new()
	_darkness.name = "Darkness"
	_darkness.color = Color(0.02, 0.02, 0.05, 0.0)
	_darkness.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_darkness.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_control.add_child(_darkness)
	root_control.move_child(_darkness, 0)
	_title_label = HudFlightWidgets.make_label("TitleLabel", 34, HudTheme.AMBER)
	_title_label.text = "BROOMMATES"
	_title_label.visible = true
	# Placa PANEL_BG: contraste sobre ceu claro; largura pela min size
	# do texto (offset_right = left) p/ a placa nao virar faixa larga.
	_title_label.add_theme_stylebox_override(&"normal", HudTheme.label_panel_style())
	_title_label.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_title_label.offset_left = 28.0
	_title_label.offset_right = 28.0
	_title_label.offset_top = 18.0
	_title_label.offset_bottom = 18.0
	root_control.add_child(_title_label)
	_prompt_label = HudFlightWidgets.make_label("ContextPrompt", 30,
			PROMPT_MAIN_COLOR)
	_prompt_label.add_theme_constant_override(&"outline_size", 10)
	_prompt_label.add_theme_stylebox_override(&"normal",
			HudTheme.label_panel_style())
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	# -56: placa termina acima da StaminaBar (-44..-32), sem sobrepor.
	_prompt_label.offset_bottom = -56.0
	root_control.add_child(_prompt_label)
	_flight.build(root_control)
	_objective_label = HudFlightWidgets.make_label("ObjectiveLabel", 26,
			PROMPT_MAIN_COLOR)
	_objective_label.add_theme_stylebox_override(&"normal", HudTheme.critical_panel_style())
	_objective_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_objective_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_objective_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	root_control.add_child(_objective_label)
	root_control.resized.connect(_place_objective)


func _process(delta: float) -> void:
	_flight.process(delta)
	if _title_label != null and _title_label.visible:
		_title_age_sec += delta
		var fade: float = (_title_age_sec - TITLE_HOLD_SEC) / TITLE_FADE_SEC
		if fade >= 1.0:
			_title_label.visible = false
			_place_objective()
		elif fade > 0.0:
			_title_label.modulate.a = 1.0 - fade


# --- Consumidores dos sinais de voo (ligados pela arena) -----------------

func on_turbo_state_changed(charge: float, active: bool,
		overheated: bool) -> void:
	_flight.on_turbo_state_changed(charge, active, overheated)


func on_landing_state_changed(state: int) -> void:
	_flight.on_landing_state_changed(state)


## What the "ready to anchor" line says after it; the split screen names a key.
func set_landing_hint(hint: String) -> void:
	_flight.landing_hint = hint


func on_board_denied(reason: StringName) -> void:
	_flight.on_board_denied(reason)


## What happened to somebody, in the toast of the refusals and not in their colour.
func show_news(text: String) -> void:
	_flight.show_toast(text, HudTheme.AMBER, NEWS_SEC)


## From 0 to 1, over the world and under the words.
func set_darkness(amount: float) -> void:
	if _darkness != null:
		_darkness.color.a = amount


func set_flight_context(in_flight_context: bool) -> void:
	_flight.set_flight_context(in_flight_context)


# --- Apresentacao existente (estamina/arremesso/reticulo/prompt) ---------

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
	_reticle.scale = Vector2(1.45, 1.45) if has_target else Vector2.ONE


## Over a raised page, it would sit on the words.
func show_reticle(shown: bool) -> void:
	_reticle.visible = shown


## Prompt contextual: linha principal (verbo do P1) + linha do P2.
## Texto vazio nas duas oculta; chamada repetida com o mesmo texto e no-op.
func set_prompt(main_text: String, sub_text: String = "") -> void:
	if main_text == _prompt_main and sub_text == _prompt_sub:
		return
	_prompt_main = main_text
	_prompt_sub = sub_text
	if _prompt_label == null:
		return
	var lines: Array[String] = []
	if not main_text.is_empty():
		lines.append(main_text)
	if not sub_text.is_empty():
		lines.append(sub_text)
	_prompt_label.text = "\n".join(lines)
	_prompt_label.visible = not lines.is_empty()


## Objetivo (ObjectiveDirector): relogio/aneis/pontos no topo, vermelho
## quando o tempo aperta. Texto vazio oculta.
func set_objective(text: String, urgent: bool = false) -> void:
	if _objective_label == null:
		return
	_objective_label.text = text
	_objective_label.visible = not text.is_empty()
	_objective_label.add_theme_color_override(&"font_color",
			DENIED_COLOR if urgent else PROMPT_MAIN_COLOR)
	_place_objective()


# The final score is wide enough to cover the game name in windows under about
# 1500 px, so a banner that would reach the name goes on the row below it.
func _place_objective() -> void:
	var width: float = _objective_label.get_combined_minimum_size().x
	var left: float = ((_objective_label.get_parent() as Control).size.x - width) * 0.5
	var title: Rect2 = _title_label.get_rect()
	var clear: bool = not _title_label.visible or left >= title.end.x + 8.0
	var top: float = 16.0 if clear else title.end.y + 8.0
	_objective_label.offset_top = top
	_objective_label.offset_bottom = top


# --- Leitura p/ testes/diagnostico ---------------------------------------

func get_objective_text() -> String:
	return _objective_label.text if _objective_label != null else ""


func get_prompt_text() -> String:
	return _prompt_label.text if _prompt_label != null else ""


func get_turbo_charge() -> float:
	return _flight.turbo_charge()


func is_turbo_active() -> bool:
	return _flight.is_turbo_active()


func is_turbo_overheated() -> bool:
	return _flight.is_turbo_overheated()


func get_landing_state() -> int:
	return _flight.landing_state()


func get_landing_text() -> String:
	return _flight.landing_text()


func get_denied_text() -> String:
	return _flight.denied_text()


func is_flight_context() -> bool:
	return _flight.is_flight_context()


func get_title_text() -> String:
	return _title_label.text if _title_label != null else ""
