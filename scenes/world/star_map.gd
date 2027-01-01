class_name StarMap
extends Node3D
## Window 3 of the Guild (GDD 2.1, 3.6 and 4.2): the three routes of the night on one more of
## its screens, each with its risk and what that pays, the Daily Expedition beside them, and
## what the one picked has in store. It only shows and asks: RouteChoice says what is on it.
##
## Tree: Office > StarMap (Node3D, star_map.tscn)
##       |- Screen (CrtScreen); Chart (MeshInstance3D, star_chart.gdshader)
##       |- Home (Marker3D); Star1..Star4 (Marker3D) > Risk (Label3D)
##       |  Pay (Label3D) under the Risk of Star2, Star3 and Star4
##       |- Modifier1, Modifier2 (Node3D) > Name, Effect (Label3D)
##       '- Point (Interactable)

const TITLE: String = "GUICHÊ 3 · MAPA ESTELAR"
const DAILY_TITLE: String = "DIÁRIA DE %02d/%02d · RISCO %d"
const RISK: String = "RISCO %d"
const PAY: String = "PEÇAS +%d%%"
const PICKED: Color = Color(1.0, 0.95, 0.82)
const OTHERS: Color = Color(0.62, 0.62, 0.78)
const PICKED_SIZE: float = 1.3
const GROW_S: float = 0.3
## One modifier alone goes in the middle of the room for two, larger.
const ALONE_SIZE: float = 1.18

var _picked: int = -1

@onready var point: Interactable = $Point
@onready var _audio: AudioManagerNode = get_node(^"/root/AudioManager")
@onready var _look: ShaderMaterial = ($Chart as MeshInstance3D).material_override as ShaderMaterial
@onready var _stars: Array[Marker3D] = [$Star1, $Star2, $Star3, $Star4]
@onready var _rows: Array[Node3D] = [$Modifier1, $Modifier2]
@onready var _row_heights: Array[float] = [_rows[0].position.y, _rows[1].position.y]


func _ready() -> void:
	MeshMerge.merge(self)
	var middle: Vector3 = ($Chart as Node3D).position
	var places: PackedVector2Array = []
	for star: Marker3D in _stars:
		places.append(Vector2(star.position.x - middle.x, star.position.y - middle.y))
	var home: Vector3 = ($Home as Node3D).position - middle
	_look.set_shader_parameter(&"home", Vector2(home.x, home.y))
	_look.set_shader_parameter(&"stars", places)


## routes has the modifiers of each one, from the least risk to the most, and then those of
## the Daily Expedition of that UTC day.
func show_routes(routes: Array[Array], picked: int, is_open: bool, day: int) -> void:
	point.words = (tr("[{grab_interact}] Escolher outra rota") if is_open
			else tr("A rota desta noite já está traçada"))
	_look.set_shader_parameter(&"picked", picked)
	_look.set_shader_parameter(&"is_open", float(is_open))
	for index: int in _stars.size():
		var worth: int = RouteModifierData.risk_of(routes[index])
		var risk: Label3D = _stars[index].get_node(^"Risk") as Label3D
		if index != RouteChoice.DAILY:
			risk.text = tr(RISK) % worth
		risk.modulate = PICKED if index == picked else OTHERS
		# The first route is always the least risk, which pays nothing more.
		var pay: Label3D = risk.get_node_or_null(^"Pay") as Label3D
		if pay != null:
			var more: int = roundi((EconomyManagerNode.DATA.route_pay(worth) - 1.0) * 100.0)
			pay.text = tr(PAY) % more if more > 0 else ""
			pay.modulate = risk.modulate
	var date: Dictionary = Time.get_date_dict_from_unix_time(day * RouteChoice.DAY_S)
	($Screen as CrtScreen).write(TITLE if picked != RouteChoice.DAILY else tr(DAILY_TITLE) % [
			date["day"], date["month"], RouteModifierData.risk_of(routes[picked])], "", "", "", "")
	_list(routes[picked])
	if picked != _picked:
		_grow(picked)


func _list(modifiers: Array) -> void:
	var middle: float = (_row_heights[0] + _row_heights[1]) * 0.5
	for index: int in _rows.size():
		var row: Node3D = _rows[index]
		row.visible = index < modifiers.size()
		if row.visible:
			var modifier: RouteModifierData = modifiers[index]
			(row.get_node(^"Name") as Label3D).text = modifier.display_name
			(row.get_node(^"Effect") as Label3D).text = modifier.description
	var is_alone: bool = modifiers.size() == 1
	_rows[0].position.y = middle if is_alone else _row_heights[0]
	_rows[0].scale = Vector3.ONE * (ALONE_SIZE if is_alone else 1.0)


func _grow(picked: int) -> void:
	var tween: Tween = create_tween().set_parallel()
	for index: int in _stars.size():
		tween.tween_property(_stars[index].get_node(^"Risk"), ^"scale", Vector3.ONE
				* (PICKED_SIZE if index == picked else 1.0), GROW_S).set_trans(
				Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _picked >= 0:
		_audio.play_at(&"ui_click", global_position)
	_picked = picked
