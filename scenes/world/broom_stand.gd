class_name BroomStand
extends StaticBody3D
## One better broom on show in the workshop (GDD 3.2 and 6.4): it turns on its base over
## its price, and a second press buys it. It only shows and asks: BroomShop sells.
##
## Tree: Workshop > BroomStand (StaticBody3D, broom_stand.tscn)
##       |- Base, Rim, Post (MeshInstance3D, joined by MeshMerge), Shape (CollisionShape3D)
##       |- Model (Node3D) > a copy of the broom's Visual, with the kit on it
##       |- Sign (Node3D) > Plate (MeshInstance3D); Title, Price, Pitch, Mark (Label3D)
##       '- Point (ConfirmPoint)

const GROUP: StringName = &"broom_stands"
const TURN_RATE: float = 0.5
const AFFORDED: Color = Color(0.62, 1.0, 0.7)
const TOO_MUCH: Color = Color(1.0, 0.95, 0.82)
const SLAM_S: float = 0.16
## From farther, only the bases and the signs are drawn.
const SHOW_M: float = 20.0

@export var broom: BroomData

@onready var point: ConfirmPoint = $Point
@onready var _economy: EconomyManagerNode = get_node(^"/root/EconomyManager")
@onready var _model: Node3D = $Model
@onready var _title: Label3D = $Sign/Title
@onready var _price: Label3D = $Sign/Price
@onready var _pitch: Label3D = $Sign/Pitch
@onready var _mark: Label3D = $Sign/Mark


func _ready() -> void:
	add_to_group(GROUP)
	MeshMerge.merge(self, [_model])
	_title.text = broom.display_name
	_pitch.text = broom.pitch
	_economy.progress_changed.connect(_write)
	_write()


func _process(delta: float) -> void:
	_model.rotate_y(TURN_RATE * delta)


## The plain broom that the kit of this model goes on.
func show_on(plain: Node3D) -> void:
	_model.add_child(plain.duplicate())
	_model.add_child(broom.make_kit())
	for part: Node in _model.find_children("*", "GeometryInstance3D", true, false):
		(part as GeometryInstance3D).visibility_range_end = SHOW_M


func stamp() -> void:
	_mark.scale = Vector3.ONE * 2.6
	create_tween().tween_property(_mark, ^"scale", Vector3.ONE, SLAM_S).set_trans(
			Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _write() -> void:
	var missing: int = broom.cost - _economy.balance
	var cost: String = Coins.text(broom.cost)
	var is_theirs: bool = _economy.broom() == broom
	var is_better: bool = broom.cost > _economy.broom().cost
	_price.text = cost
	_price.modulate = AFFORDED if is_better and missing <= 0 else TOO_MUCH
	_price.visible = is_better
	_mark.text = "DE VOCÊS" if is_theirs else ("" if is_better else "PASSADA")
	if is_theirs:
		point.offer("É a vassoura de vocês, esperando no cais", "")
	elif not is_better:
		point.offer("A vassoura de vocês já é melhor", "")
	elif missing > 0:
		point.offer("Faltam %s moedas para a %s" % [
				Coins.text(missing), broom.display_name], "")
	else:
		point.offer("[E] Comprar a %s · %s moedas" % [broom.display_name, cost],
				"[E] de novo compra: sobram %s, a cota pede %s" % [Coins.text(-missing),
				Coins.text(_economy.quota + _economy.inspection_fee())])
