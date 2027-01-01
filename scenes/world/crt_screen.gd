class_name CrtScreen
extends Node3D
## One of the Guild's old screens: a title, one thing big enough to read from the
## dock, two columns under it and a line at the foot.
##
## Tree: CrtScreen (Node3D, crt_screen.tscn)
##       |- Set (hub_crt_screen.glb) > Body, Glass (MeshInstance3D, joined by MeshMerge)
##       '- Title, Big, Names, Values, Foot, Mark (Label3D)

const POP_S: float = 0.3
const SLAM_S: float = 0.16
const BIG_WIDTH_M: float = 1.7

var _popping: Tween = null

@onready var _title: Label3D = $Title
@onready var _big: Label3D = $Big
@onready var _names: Label3D = $Names
@onready var _values: Label3D = $Values
@onready var _foot: Label3D = $Foot
@onready var _mark: Label3D = $Mark


func _ready() -> void:
	MeshMerge.merge(self)


## names and values have one line for each row.
func write(title: String, big: String, names: String, values: String, foot: String) -> void:
	_title.text = title
	_names.text = names
	_values.text = values
	_foot.text = foot
	if big != _big.text:
		_big.text = big
		_pop(minf(BIG_WIDTH_M / _big_width_m(), 1.0))


## What the stamp leaves in the place of the columns; "" gives them back.
func mark(words: String) -> void:
	if words == _mark.text:
		return
	_names.visible = words.is_empty()
	_values.visible = words.is_empty()
	_mark.text = words
	_mark.scale = Vector3.ONE * 2.6
	create_tween().tween_property(_mark, ^"scale", Vector3.ONE, SLAM_S).set_trans(
			Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _big_width_m() -> float:
	return _big.pixel_size * ThemeDB.fallback_font.get_string_size(
			tr(_big.text), HORIZONTAL_ALIGNMENT_LEFT, -1, _big.font_size).x


func _pop(size: float) -> void:
	if _popping != null:
		_popping.kill()
	_big.scale = Vector3.ONE * size * 1.25
	_popping = create_tween()
	_popping.tween_property(_big, ^"scale", Vector3.ONE * size, POP_S).set_trans(
			Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
