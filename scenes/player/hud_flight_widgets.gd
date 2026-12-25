class_name HudFlightWidgets
extends RefCounted
## Widgets de voo do PlayerHud (extraidos pelo teto de linhas): barra
## de turbo, indicador de pouso e toast de negacao, filhos diretos do
## RootControl (nomes TurboBar/TurboLabel/LandingIndicator/DeniedToast
## preservados p/ testes). Consomem sinais ja existentes via handlers
## ligados pela arena; aqui so apresenta. Widgets so em contexto de
## voo e a barra some cheia/ociosa, como a de estamina.

const TURBO_IDLE_COLOR: Color = Color(0.35, 0.85, 0.8, 1.0)
const TURBO_ACTIVE_COLOR: Color = Color(1.0, 0.72, 0.25, 1.0)
const TURBO_HOT_COLOR: Color = Color(1.0, 0.3, 0.22, 1.0)
const DENIED_COLOR: Color = Color(1.0, 0.55, 0.4, 1.0)
const PROMPT_MAIN_COLOR: Color = Color(1.0, 0.98, 0.9, 1.0)
const DENIED_TOAST_SEC: float = 1.8
## Why a press did nothing; no text means that there is nothing to say.
const DENIALS: Dictionary[StringName, String] = {
	&"no_anchored_broom_in_range": "Sem vassoura ancorada por perto — chegue perto dela",
	&"hands_full": "Mãos ocupadas — guarde a caixa no cesto ou solte antes de embarcar",
	&"seat_occupied": "Seu assento está ocupado",
	&"broom_not_anchored": "Pouse e ancore antes de desembarcar",
	&"shield_charging": "O escudo ainda está recarregando",
	&"bait_out": "A isca ainda está solta por aí",
	&"seat_without_verb": "Este assento não usa o [F]",
	&"seat_without_winch": "O guincho é de outro assento",
	&"seat_without_crane": "Quem paira a vassoura é o assento da direção",
	&"crane_on_ground": "Decole antes de pairar",
	&"seat_without_horn": "A buzina é do piloto, com quatro a bordo",
	&"flight_horn_in_front": "Neste voo a buzina é de quem vai na frente",
	&"horn_out_of_breath": "A buzina ainda está tomando fôlego",
	&"crate_taken": "Outro aprendiz pegou a caixa primeiro",
	&"book_taken": "O Grimório já está com outro aprendiz",
	&"book_adrift": "O Grimório caiu! Sigam o farol: 60 s para o resgate",
	&"book_lost": "O Grimório se perdeu até a próxima noite",
	&"spell_spent": "Sem carga de magia: copiem uma em um altar com o Grimório",
	&"spell_resting": "Sua magia ainda está recarregando",
	&"spell_no_target": "Mire em um amigo ou em uma caixa por perto",
	&"spell_no_metal": "Nenhum metal solto por perto para o Ímã",
	&"contract_hands_full": "Mãos ocupadas: solte a caixa para ler o Contrato",
	&"not_seated": "",
	&"flight_in_the_air": "Pousem para trocar o voo",
	&"flight_for_pairs": "Os outros voos são só para dupla",
	&"flight_without_crane": "Neste voo ninguém paira a vassoura no lugar",
	&"expedition_needs_crew": "Expedição é de 2 a 4: chame alguém no orelhão da vila",
	&"sale_open": "Fechem a venda no balcão da Guilda antes de sair",
}
const DENIED_OTHERWISE: String = "Não deu — tente perto da vassoura ancorada"
## Espelha Broom.LandingState (ordem travada no broom.gd); int p/ nao
## acoplar o HUD a classe da vassoura.
const LANDING_AIRBORNE: int = 0
const LANDING_APPROACH: int = 1
const LANDING_READY: int = 2
const LANDING_ANCHORED: int = 3

var landing_hint: String = " — [Enter] freio"

var _turbo_bar: ProgressBar = null
var _turbo_fill: StyleBoxFlat = null
var _turbo_label: Label = null
var _landing_label: Label = null
var _denied_label: Label = null
var _flight_context: bool = false
var _turbo_charge: float = 1.0
var _turbo_active: bool = false
var _turbo_overheated: bool = false
var _landing_state: int = LANDING_AIRBORNE
var _denied_timer: float = 0.0


## Pilha de voo (inferior esquerdo): pouso / rotulo turbo / barra
## turbo + toast de negacao no centro.
func build(root_control: Control) -> void:
	# The stack ends above the two-line prompt box (top edge at -155): beside
	# it, the longest text covers the prompt in windows under about 1760 px.
	_landing_label = make_label("LandingIndicator", 24, Color(0.45, 1.0, 0.55))
	_place_bottom_left(_landing_label, -244.0, -212.0, 460.0)
	root_control.add_child(_landing_label)
	_turbo_label = make_label("TurboLabel", 16, PROMPT_MAIN_COLOR)
	_turbo_label.text = "TURBO"
	_place_bottom_left(_turbo_label, -210.0, -188.0, 460.0)
	root_control.add_child(_turbo_label)
	_turbo_bar = ProgressBar.new()
	_turbo_bar.name = "TurboBar"
	_turbo_bar.min_value = 0.0
	_turbo_bar.max_value = 100.0
	_turbo_bar.value = 100.0
	_turbo_bar.show_percentage = false
	_turbo_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Trilho vem do tema; so o fill e override (cor muda c/ estado).
	_turbo_fill = HudTheme.bar_style(TURBO_IDLE_COLOR)
	_turbo_bar.add_theme_stylebox_override(&"fill", _turbo_fill)
	_place_bottom_left(_turbo_bar, -186.0, -168.0, 268.0)
	root_control.add_child(_turbo_bar)
	_denied_label = make_label("DeniedToast", 26, DENIED_COLOR)
	_denied_label.add_theme_stylebox_override(&"normal", HudTheme.label_panel_style())
	_denied_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_denied_label.set_anchors_preset(Control.PRESET_CENTER)
	_denied_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_denied_label.grow_vertical = Control.GROW_DIRECTION_BOTH
	_denied_label.offset_top = 54.0
	_denied_label.offset_bottom = 90.0
	root_control.add_child(_denied_label)
	refresh()


static func make_label(label_name: String, font_size: int,
		color: Color) -> Label:
	var label: Label = Label.new()
	label.name = label_name
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.visible = false
	return label


func _place_bottom_left(control: Control, top: float, bottom: float,
		right: float) -> void:
	control.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	control.grow_horizontal = Control.GROW_DIRECTION_END
	control.grow_vertical = Control.GROW_DIRECTION_BEGIN
	control.offset_left = 28.0
	control.offset_right = right
	control.offset_top = top
	control.offset_bottom = bottom


## Pulso do "pronto p/ ancorar", pisca do superaquecido e fade do toast.
func process(delta: float) -> void:
	var time_sec: float = float(Time.get_ticks_msec()) / 1000.0
	if _landing_label != null and _landing_label.visible \
			and _landing_state == LANDING_READY:
		_landing_label.modulate.a = 0.72 + 0.28 * sin(time_sec * 6.0)
	if _turbo_fill != null and _turbo_overheated:
		var blink: float = 0.55 + 0.45 * sin(time_sec * 10.0)
		_turbo_fill.bg_color = TURBO_HOT_COLOR.darkened(1.0 - blink)
	if _denied_timer > 0.0:
		_denied_timer = maxf(_denied_timer - delta, 0.0)
		if _denied_label != null:
			_denied_label.modulate.a = clampf(_denied_timer / 0.5, 0.0, 1.0)
			_denied_label.visible = _denied_timer > 0.0


## Broom.turbo_state_changed(charge 0..1, active, overheated).
func on_turbo_state_changed(charge: float, active: bool,
		overheated: bool) -> void:
	_turbo_charge = clampf(charge, 0.0, 1.0)
	_turbo_active = active
	_turbo_overheated = overheated
	if _turbo_bar != null:
		_turbo_bar.value = _turbo_charge * 100.0
	if _turbo_fill != null and not overheated:
		_turbo_fill.bg_color = TURBO_ACTIVE_COLOR if active \
				else TURBO_IDLE_COLOR
	if _turbo_label != null:
		_turbo_label.text = "TURBO — SUPERAQUECIDO, solte o Shift" \
				if overheated else "TURBO"
		_turbo_label.add_theme_color_override(&"font_color",
				TURBO_HOT_COLOR if overheated else PROMPT_MAIN_COLOR)
	refresh()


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
				_landing_label.text = "POUSO: pronto p/ ancorar" + landing_hint
				_set_landing_color(Color(0.45, 1.0, 0.55))
			LANDING_ANCHORED:
				_landing_label.text = "ANCORADO — [E] desembarcar"
				_set_landing_color(Color(0.6, 0.95, 0.7, 0.9))
			_:
				_landing_label.text = ""
	refresh()


## SeatController.board_denied/disembark_denied(reason): negacao
## legivel, nunca silencio (E sem efeito explica o porque por ~1,8s).
func on_board_denied(reason: StringName) -> void:
	var text: String = DENIALS.get(reason, DENIED_OTHERWISE)
	if not text.is_empty(): show_toast(text, DENIED_COLOR, DENIED_TOAST_SEC)


func show_toast(text: String, color: Color, seconds: float) -> void:
	if _denied_label == null:
		return
	_denied_label.text = text
	_denied_label.add_theme_color_override(&"font_color", color)
	_denied_label.modulate.a = 1.0
	_denied_label.visible = true
	_denied_timer = seconds


## Tripulacao embarcada (arena informa): widgets so nesse contexto.
func set_flight_context(in_flight_context: bool) -> void:
	if in_flight_context == _flight_context:
		return
	_flight_context = in_flight_context
	refresh()


func _set_landing_color(color: Color) -> void:
	_landing_label.add_theme_color_override(&"font_color", color)


func refresh() -> void:
	var show_turbo: bool = _flight_context and (_turbo_active \
			or _turbo_overheated or _turbo_charge < 0.999)
	if _turbo_bar != null:
		_turbo_bar.visible = show_turbo
	if _turbo_label != null:
		_turbo_label.visible = show_turbo
	if _landing_label != null:
		_landing_label.visible = _flight_context \
				and _landing_state != LANDING_AIRBORNE \
				and not _landing_label.text.is_empty()


func turbo_charge() -> float:
	return _turbo_charge


func is_turbo_active() -> bool:
	return _turbo_active


func is_turbo_overheated() -> bool:
	return _turbo_overheated


func landing_state() -> int:
	return _landing_state


func landing_text() -> String:
	return _landing_label.text if _landing_label != null else ""


func denied_text() -> String:
	return _denied_label.text if _denied_label != null else ""


func is_flight_context() -> bool:
	return _flight_context
