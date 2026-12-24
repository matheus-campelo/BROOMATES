class_name HudTheme
extends RefCounted
## Tema proprio do jogo (Onda 3): um Theme so, aplicado a raiz do HUD, do
## menu e do lobby, em vez de overrides soltos por widget. Fonte display do SISTEMA com
## pilha de fallback (sem asset de fonte no repo, sem licenca nova):
## tenta display arredondadas comuns e cai p/ sans do sistema; o peso
## 700 e o contorno escuro dao a leitura "toy" em qualquer plataforma.
## Cores da direcao de arte: creme quente, ambar, teal profundo, couro.

const CREAM: Color = Color(1.0, 0.98, 0.90)
const AMBER: Color = Color(1.0, 0.72, 0.25)
const CORAL: Color = Color(1.0, 0.66, 0.54)
const INK: Color = Color(0.05, 0.08, 0.10, 0.95)
const PANEL_BG: Color = Color(0.07, 0.14, 0.16, 0.72)
const BAR_BG: Color = Color(0.05, 0.08, 0.10, 0.55)
const BAR_FILL: Color = Color(0.35, 0.85, 0.80)
## Estamina: violeta magico, distinto do teal do turbo (BAR_FILL).
const STAMINA_FILL: Color = Color(0.62, 0.52, 1.0)
const DISPLAY_FONTS: Array[String] = [
	"Fredoka", "Baloo 2", "Comic Sans MS", "Chalkboard SE",
	"Segoe UI", "Verdana", "Noto Sans", "DejaVu Sans", "Liberation Sans",
]

## Theme variation for the buttons of the main menu and the lobby.
const BIG_BUTTON: StringName = &"BigButton"

static var _cached: Theme = null


## Fonte display do sistema (fallback em cadeia, nunca nula).
static func display_font() -> SystemFont:
	var font: SystemFont = SystemFont.new()
	font.font_names = PackedStringArray(DISPLAY_FONTS)
	font.font_weight = 700
	font.allow_system_fallback = true
	font.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	font.generate_mipmaps = true
	return font


static func bar_style(color: Color) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(6)
	style.set_border_width_all(2)
	style.border_color = INK
	return style


## Fundo de placa p/ labels sobre ceu claro (objetivo/prompt/titulo):
## PANEL_BG translucido com respiro p/ o contorno nao encostar na borda.
static func label_panel_style() -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = PANEL_BG
	style.set_corner_radius_all(10)
	style.set_border_width_all(2)
	var border: Color = AMBER
	border.a = 0.55
	style.border_color = border
	style.set_content_margin_all(6.0)
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	return style


## Theme compartilhado (cache: todas as telas usam o mesmo).
static func build() -> Theme:
	if _cached != null:
		return _cached
	var theme: Theme = Theme.new()
	theme.default_font = display_font()
	theme.default_font_size = 20
	# Label: creme com contorno tinta (legivel sobre ceu e mercado).
	theme.set_color(&"font_color", &"Label", CREAM)
	theme.set_color(&"font_outline_color", &"Label", INK)
	theme.set_color(&"font_shadow_color", &"Label", Color(0, 0, 0, 0.35))
	theme.set_constant(&"outline_size", &"Label", 8)
	theme.set_constant(&"shadow_offset_x", &"Label", 2)
	theme.set_constant(&"shadow_offset_y", &"Label", 2)
	theme.set_font_size(&"font_size", &"Label", 20)
	# ProgressBar (estamina/arremesso/turbo): trilho tinta, fill teal.
	theme.set_stylebox(&"background", &"ProgressBar", bar_style(BAR_BG))
	theme.set_stylebox(&"fill", &"ProgressBar", bar_style(BAR_FILL))
	theme.set_color(&"font_color", &"ProgressBar", CREAM)
	theme.set_font_size(&"font_size", &"ProgressBar", 14)
	# Panel/Button: prontos p/ menus diegeticos futuros, mesma lingua.
	var panel: StyleBoxFlat = StyleBoxFlat.new()
	panel.bg_color = PANEL_BG
	panel.set_corner_radius_all(14)
	panel.set_border_width_all(3)
	panel.border_color = AMBER
	panel.set_content_margin_all(16.0)
	theme.set_stylebox(&"panel", &"Panel", panel)
	theme.set_stylebox(&"panel", &"PanelContainer", panel)
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled"]:
		var button: StyleBoxFlat = bar_style(PANEL_BG)
		button.set_corner_radius_all(10)
		button.border_color = AMBER if state != &"disabled" else INK
		theme.set_stylebox(state, &"Button", button)
	theme.set_color(&"font_color", &"Button", CREAM)
	theme.set_color(&"font_hover_color", &"Button", AMBER)
	theme.set_font_size(&"font_size", &"Button", 20)
	_add_menu_styles(theme)
	_cached = theme
	return theme


static func _add_menu_styles(theme: Theme) -> void:
	theme.set_type_variation(BIG_BUTTON, &"Button")
	theme.set_font_size(&"font_size", BIG_BUTTON, 34)
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus"]:
		var lit: bool = state != &"normal" and state != &"disabled"
		theme.set_stylebox(state, BIG_BUTTON, _menu_box(lit, 26.0))
	for state: StringName in [&"font_hover_color", &"font_focus_color",
			&"font_pressed_color", &"font_hover_pressed_color"]:
		theme.set_color(state, BIG_BUTTON, INK)
	theme.set_stylebox(&"normal", &"LineEdit", _menu_box(false, 22.0))
	theme.set_stylebox(&"read_only", &"LineEdit", _menu_box(false, 22.0))
	var field_focus: StyleBoxFlat = _menu_box(false, 22.0)
	field_focus.draw_center = false
	field_focus.border_color = CREAM
	field_focus.set_border_width_all(5)
	theme.set_stylebox(&"focus", &"LineEdit", field_focus)
	theme.set_font_size(&"font_size", &"LineEdit", 34)
	theme.set_color(&"font_color", &"LineEdit", CREAM)
	theme.set_color(&"font_uneditable_color", &"LineEdit", CREAM)
	theme.set_color(&"font_placeholder_color", &"LineEdit", Color(CREAM, 0.45))
	theme.set_color(&"caret_color", &"LineEdit", AMBER)
	theme.set_color(&"selection_color", &"LineEdit", Color(AMBER, 0.35))


static func _menu_box(lit: bool, side_margin: float) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = AMBER if lit else Color(PANEL_BG, 0.86)
	box.border_color = CREAM if lit else Color(AMBER, 0.75)
	box.set_border_width_all(3)
	box.set_corner_radius_all(18)
	box.set_content_margin_all(12.0)
	box.content_margin_left = side_margin
	box.content_margin_right = side_margin
	box.shadow_color = Color(INK, 0.35)
	box.shadow_size = 6
	box.shadow_offset = Vector2(0.0, 5.0)
	return box
