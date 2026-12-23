class_name PlayerHud
extends CanvasLayer
## HUD minimo do mago (sem menus em tela cheia durante a acao, GDD §1.3 e §7).
## Reticulo, estamina (oculta cheia), carga de arremesso, prompt contextual
## (texto decidido pela arena) e, desde a Onda 2 (juice), widgets de voo no
## canto inferior esquerdo: barra de turbo, indicador de pouso e toast de
## negacao, sob tema proprio (HudTheme: fonte display do sistema c/
## fallback) e com titulo BROOMMATES no canto. Consomem sinais ja
## existentes via handlers ligados pela arena
## (GreyboxArena._bind_juice): Broom.turbo_state_changed ->
## on_turbo_state_changed; Broom.landing_state_changed ->
## on_landing_state_changed; SeatController.board_denied/disembark_denied ->
## on_board_denied. Aqui so apresenta (sem ler Input/estado); widgets de voo
## so em contexto de voo (set_flight_context) e a barra some cheia/ociosa,
## como a de estamina. Criados em codigo: sem editar wizard_player.tscn.

const RETICLE_IDLE_COLOR: Color = Color(1.0, 1.0, 1.0, 0.55)
const RETICLE_ACTIVE_COLOR: Color = Color(1.0, 0.9, 0.45, 0.95)
const PROMPT_MAIN_COLOR: Color = Color(1.0, 0.98, 0.9, 1.0)
const TURBO_IDLE_COLOR: Color = Color(0.35, 0.85, 0.8, 1.0)
const TURBO_ACTIVE_COLOR: Color = Color(1.0, 0.72, 0.25, 1.0)
const TURBO_HOT_COLOR: Color = Color(1.0, 0.3, 0.22, 1.0)
const DENIED_COLOR: Color = Color(1.0, 0.55, 0.4, 1.0)
const DENIED_TOAST_SEC: float = 1.8
## Espelha Broom.LandingState (ordem travada no broom.gd); int p/ nao
## acoplar o HUD a classe da vassoura.
const LANDING_AIRBORNE: int = 0; const LANDING_APPROACH: int = 1
const LANDING_READY: int = 2; const LANDING_ANCHORED: int = 3

var _prompt_label: Label = null; var _prompt_main: String = ""
var _prompt_sub: String = ""; var _turbo_bar: ProgressBar = null
var _turbo_fill: StyleBoxFlat = null; var _turbo_label: Label = null
var _landing_label: Label = null; var _denied_label: Label = null
var _flight_context: bool = false; var _turbo_charge: float = 1.0
var _turbo_active: bool = false; var _turbo_overheated: bool = false
var _landing_state: int = LANDING_AIRBORNE; var _denied_timer: float = 0.0
var _title_label: Label = null; var _objective_label: Label = null

@onready var _reticle: ColorRect = $RootControl/Reticle
@onready var _stamina_bar: ProgressBar = $RootControl/StaminaBar
@onready var _throw_bar: ProgressBar = $RootControl/ThrowBar

func _ready() -> void:
	if _throw_bar != null: _throw_bar.visible = false
	if _stamina_bar != null: _stamina_bar.visible = false
	if _reticle != null: _reticle.color = RETICLE_IDLE_COLOR
	var root_control: Control = $RootControl as Control
	if root_control == null: return
	root_control.theme = HudTheme.build()
	_title_label = _make_label("TitleLabel", 34, HudTheme.AMBER)
	_title_label.text = "BROOMMATES"
	_title_label.visible = true
	_title_label.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_title_label.offset_left = 28.0; _title_label.offset_right = 460.0
	_title_label.offset_top = 18.0; _title_label.offset_bottom = 64.0
	root_control.add_child(_title_label)
	_prompt_label = _make_label("ContextPrompt", 30, PROMPT_MAIN_COLOR)
	_prompt_label.add_theme_constant_override(&"outline_size", 10)  # prompt > tema
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_prompt_label.offset_bottom = -36.0
	root_control.add_child(_prompt_label)
	_build_flight_widgets(root_control)
	_denied_label = _make_label("DeniedToast", 26, DENIED_COLOR)
	_denied_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_denied_label.set_anchors_preset(Control.PRESET_CENTER)
	_denied_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_denied_label.grow_vertical = Control.GROW_DIRECTION_BOTH
	_denied_label.offset_top = 54.0; _denied_label.offset_bottom = 90.0
	root_control.add_child(_denied_label)
	_objective_label = _make_label("ObjectiveLabel", 26, PROMPT_MAIN_COLOR)
	_objective_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_objective_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_objective_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_objective_label.offset_top = 16.0; _objective_label.offset_bottom = 56.0
	root_control.add_child(_objective_label)
	_refresh_flight_widgets()

## Pilha de voo (inferior esquerdo): pouso / rotulo turbo / barra turbo.
func _build_flight_widgets(root_control: Control) -> void:
	_landing_label = _make_label("LandingIndicator", 24, Color(0.45, 1.0, 0.55))
	_place_bottom_left(_landing_label, -116.0, -84.0, 460.0)
	root_control.add_child(_landing_label)
	_turbo_label = _make_label("TurboLabel", 16, PROMPT_MAIN_COLOR)
	_turbo_label.text = "TURBO"
	_place_bottom_left(_turbo_label, -82.0, -60.0, 460.0)
	root_control.add_child(_turbo_label)
	_turbo_bar = ProgressBar.new(); _turbo_bar.name = "TurboBar"
	_turbo_bar.min_value = 0.0; _turbo_bar.max_value = 100.0
	_turbo_bar.value = 100.0; _turbo_bar.show_percentage = false
	_turbo_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Trilho vem do tema; so o fill e override (cor muda c/ estado).
	_turbo_fill = HudTheme.bar_style(TURBO_IDLE_COLOR)
	_turbo_bar.add_theme_stylebox_override(&"fill", _turbo_fill)
	_place_bottom_left(_turbo_bar, -58.0, -40.0, 268.0)
	root_control.add_child(_turbo_bar)

func _make_label(label_name: String, font_size: int, color: Color) -> Label:
	var label: Label = Label.new(); label.name = label_name
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE; label.visible = false
	return label

func _place_bottom_left(control: Control, top: float, bottom: float, right: float) -> void:
	control.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	control.grow_horizontal = Control.GROW_DIRECTION_END
	control.grow_vertical = Control.GROW_DIRECTION_BEGIN
	control.offset_left = 28.0; control.offset_right = right
	control.offset_top = top; control.offset_bottom = bottom

## Pulso do "pronto p/ ancorar", pisca do superaquecido e fade do toast.
func _process(delta: float) -> void:
	var time_sec: float = float(Time.get_ticks_msec()) / 1000.0
	if _landing_label != null and _landing_label.visible and _landing_state == LANDING_READY:
		_landing_label.modulate.a = 0.72 + 0.28 * sin(time_sec * 6.0)
	if _turbo_fill != null and _turbo_overheated:
		var blink: float = 0.55 + 0.45 * sin(time_sec * 10.0)
		_turbo_fill.bg_color = TURBO_HOT_COLOR.darkened(1.0 - blink)
	if _denied_timer > 0.0:
		_denied_timer = maxf(_denied_timer - delta, 0.0)
		if _denied_label != null:
			_denied_label.modulate.a = clampf(_denied_timer / 0.5, 0.0, 1.0)
			_denied_label.visible = _denied_timer > 0.0

# --- Consumidores dos sinais de voo (ligados pela arena) -------------------
## Broom.turbo_state_changed(charge 0..1, active, overheated).
func on_turbo_state_changed(charge: float, active: bool, overheated: bool) -> void:
	_turbo_charge = clampf(charge, 0.0, 1.0)
	_turbo_active = active; _turbo_overheated = overheated
	if _turbo_bar != null: _turbo_bar.value = _turbo_charge * 100.0
	if _turbo_fill != null and not overheated:
		_turbo_fill.bg_color = TURBO_ACTIVE_COLOR if active else TURBO_IDLE_COLOR
	if _turbo_label != null:
		_turbo_label.text = "TURBO — SUPERAQUECIDO, solte o Shift" if overheated else "TURBO"
		_turbo_label.add_theme_color_override(&"font_color",
				TURBO_HOT_COLOR if overheated else PROMPT_MAIN_COLOR)
	_refresh_flight_widgets()

## Broom.landing_state_changed(state: Broom.LandingState).
func on_landing_state_changed(state: int) -> void:
	_landing_state = state
	if _landing_label != null:
		_landing_label.modulate.a = 1.0
		match state:
			LANDING_APPROACH:
				_landing_label.text = "POUSO: aproximando — desça devagar"
				_set_landing_color(Color(1.0, 0.8, 0.35))
			LANDING_READY:
				_landing_label.text = "POUSO: pronto p/ ancorar — [Enter] freio"
				_set_landing_color(Color(0.45, 1.0, 0.55))
			LANDING_ANCHORED:
				_landing_label.text = "ANCORADO — [E] desembarcar"
				_set_landing_color(Color(0.6, 0.95, 0.7, 0.9))
			_:
				_landing_label.text = ""
	_refresh_flight_widgets()

## SeatController.board_denied/disembark_denied(reason): negacao legivel,
## nunca silencio (E sem efeito explica o porque por ~1,8s).
func on_board_denied(reason: StringName) -> void:
	var text: String = ""
	match reason:
		&"no_anchored_broom_in_range": text = "Sem vassoura ancorada por perto — chegue perto dela"
		&"hands_full": text = "Mãos ocupadas — guarde a caixa no cesto ou solte antes de embarcar"
		&"seat_occupied": text = "Seu assento está ocupado"
		&"broom_not_anchored": text = "Pouse e ancore antes de desembarcar"
		&"not_seated": text = ""
		_: text = "Não deu — tente perto da vassoura ancorada"
	if text.is_empty() or _denied_label == null: return
	_denied_label.text = text; _denied_label.modulate.a = 1.0
	_denied_label.visible = true; _denied_timer = DENIED_TOAST_SEC

## Tripulacao embarcada (arena informa): widgets de voo so nesse contexto.
func set_flight_context(in_flight_context: bool) -> void:
	if in_flight_context == _flight_context: return
	_flight_context = in_flight_context; _refresh_flight_widgets()

func _set_landing_color(color: Color) -> void:
	_landing_label.add_theme_color_override(&"font_color", color)

func _refresh_flight_widgets() -> void:
	var show_turbo: bool = _flight_context and (_turbo_active \
			or _turbo_overheated or _turbo_charge < 0.999)
	if _turbo_bar != null: _turbo_bar.visible = show_turbo
	if _turbo_label != null: _turbo_label.visible = show_turbo
	if _landing_label != null:
		_landing_label.visible = _flight_context \
				and _landing_state != LANDING_AIRBORNE \
				and not _landing_label.text.is_empty()

# --- Apresentacao existente (estamina/arremesso/reticulo/prompt) -----------
func set_stamina(current: float, max_value: float) -> void:
	if _stamina_bar == null: return
	_stamina_bar.max_value = max_value; _stamina_bar.value = current
	_stamina_bar.visible = current < (max_value - 0.5)

func set_throw_charge(ratio: float, charging: bool) -> void:
	if _throw_bar == null: return
	_throw_bar.visible = charging
	_throw_bar.value = clampf(ratio, 0.0, 1.0) * 100.0

func set_interact_hint(has_target: bool) -> void:
	if _reticle == null: return
	_reticle.color = RETICLE_ACTIVE_COLOR if has_target else RETICLE_IDLE_COLOR
	_reticle.scale = Vector2(1.45, 1.45) if has_target else Vector2.ONE

## Prompt contextual: linha principal (verbo do P1) + linha do P2.
## Texto vazio nas duas oculta; chamada repetida com o mesmo texto e no-op.
func set_prompt(main_text: String, sub_text: String = "") -> void:
	if main_text == _prompt_main and sub_text == _prompt_sub: return
	_prompt_main = main_text; _prompt_sub = sub_text
	if _prompt_label == null: return
	var lines: Array[String] = []
	if not main_text.is_empty(): lines.append(main_text)
	if not sub_text.is_empty(): lines.append(sub_text)
	_prompt_label.text = "\n".join(lines)
	_prompt_label.visible = not lines.is_empty()

## Objetivo (ObjectiveDirector): relogio/aneis/pontos no topo, vermelho
## quando o tempo aperta. Texto vazio oculta.
func set_objective(text: String, urgent: bool = false) -> void:
	if _objective_label == null: return
	_objective_label.text = text
	_objective_label.visible = not text.is_empty()
	_objective_label.add_theme_color_override(&"font_color",
		DENIED_COLOR if urgent else PROMPT_MAIN_COLOR)
func get_objective_text() -> String:
	return _objective_label.text if _objective_label != null else ""
func get_prompt_text() -> String:
	return _prompt_label.text if _prompt_label != null else ""

# --- Leitura p/ testes/diagnostico ------------------------------------------
func get_turbo_charge() -> float: return _turbo_charge
func is_turbo_active() -> bool: return _turbo_active
func is_turbo_overheated() -> bool: return _turbo_overheated
func get_landing_state() -> int: return _landing_state
func get_landing_text() -> String:
	return _landing_label.text if _landing_label != null else ""
func get_denied_text() -> String:
	return _denied_label.text if _denied_label != null else ""
func is_flight_context() -> bool: return _flight_context
func get_title_text() -> String:
	return _title_label.text if _title_label != null else ""
