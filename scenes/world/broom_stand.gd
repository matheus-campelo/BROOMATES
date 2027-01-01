class_name BroomStand
extends StaticBody3D
## One better broom on show in the workshop (GDD 3.2 and 6.4): it turns on its base over
## its price, and a second press buys it. It only shows and asks: BroomShop sells.
##
## Tree: Workshop > BroomStand (StaticBody3D, broom_stand.tscn)
##       |- Pedestal (hub_broom_pedestal.glb, joined by MeshMerge), Shape (CollisionShape3D)
##       |- Model (Node3D) > the kit of the broom
##       |- Sign (Node3D) > Board (SignBoard, without words); Title, Price, Pitch, Mark (Label3D)
##       '- Point (PurchasePoint)

const GROUP: StringName = &"broom_stands"
const TURN_RATE: float = 0.5
const AFFORDED: Color = Color(0.62, 1.0, 0.7)
const TOO_MUCH: Color = Color(1.0, 0.95, 0.82)
const SLAM_S: float = 0.16
## From farther, only the bases and the signs are drawn.
const SHOW_M: float = 20.0

@export var broom: BroomData

@onready var point: PurchasePoint = $Point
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


## Joined whole: nothing leans on a stand, and the home has few draw calls to spare.
func show_broom() -> void:
	var model: Node3D = broom.kit.instantiate() as Node3D
	MeshMerge.merge(model)
	_model.add_child(model)
	for part: Node in _model.find_children("*", "GeometryInstance3D", true, false):
		(part as GeometryInstance3D).visibility_range_end = SHOW_M


func stamp() -> void:
	_mark.scale = Vector3.ONE * 2.6
	create_tween().tween_property(_mark, ^"scale", Vector3.ONE, SLAM_S).set_trans(
			Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _write() -> void:
	var is_theirs: bool = _economy.broom() == broom
	var is_better: bool = broom.cost > _economy.broom().cost
	_price.text = Coins.text(broom.cost)
	_price.modulate = TOO_MUCH
	_price.visible = is_better
	_mark.text = "DE VOCÊS" if is_theirs else ("" if is_better else "PASSADA")
	if is_theirs:
		point.offer("É a vassoura de vocês, esperando no cais", "")
	elif not is_better:
		point.offer("A vassoura de vocês já é melhor", "")
	elif point.offer_purchase(tr("a %s") % tr(broom.display_name), broom.cost):
		_price.modulate = AFFORDED
