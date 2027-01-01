class_name CosmeticStand
extends StaticBody3D
## One hat or beard on a wooden head beside the mirror (GDD 4.1 and 6.3): two presses buy
## it for the group, one wears it or takes it off. It only shows and asks: Wardrobe says
## who wears what.
##
## Tree: MirrorCorner > CosmeticStand (StaticBody3D, cosmetic_stand.tscn)
##       |- Wood (Node3D) > Bust (hub_cosmetic_bust.glb), the head on its foot and the plate,
##       |  joined by MirrorCorner
##       |- Shape (CollisionShape3D)
##       |- HatPlace, BeardPlace (Marker3D), one of them with the piece
##       |- Tag (Node3D) > Price, Mark (Label3D)
##       '- Point (PurchasePoint)

const GROUP: StringName = &"cosmetic_stands"
## From farther, only the wood is drawn.
const SHOW_M: float = 20.0
const LIFT_M: float = 0.13
const LIFT_PER_S: float = 5.0
const SWAY_RAD: float = 0.35
const SWAY_RAD_PER_S: float = 2.2
const SLAM_S: float = 0.16

@export var cosmetic: CosmeticData

## Whether this computer's player wears it.
var is_worn: bool = false:
	set(value):
		if value != is_worn:
			is_worn = value
			_write()
## Whether it is the one that this computer's player would use now.
var is_near: bool = false

var _is_theirs: bool = false
var _lift: float = 0.0
var _swayed_s: float = 0.0

@onready var point: PurchasePoint = $Point
@onready var _economy: EconomyManagerNode = get_node(^"/root/EconomyManager")
@onready var _audio: AudioManagerNode = get_node(^"/root/AudioManager")
@onready var _piece: Node3D = cosmetic.make_piece()
@onready var _price: Label3D = $Tag/Price
@onready var _mark: Label3D = $Tag/Mark


func _ready() -> void:
	add_to_group(GROUP)
	(get_node(^"HatPlace" if cosmetic.slot == &"hat" else ^"BeardPlace")).add_child(_piece)
	for part: GeometryInstance3D in _piece.find_children("*", "GeometryInstance3D", true, false):
		part.visibility_range_end = SHOW_M
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_is_theirs = _economy.has_cosmetic(cosmetic)
	_economy.progress_changed.connect(_write)
	_write()


func _process(delta: float) -> void:
	_lift = move_toward(_lift, float(is_near), LIFT_PER_S * delta)
	_swayed_s = _swayed_s + delta if is_near else 0.0
	var eased: float = smoothstep(0.0, 1.0, _lift)
	_piece.position.y = LIFT_M * eased
	_piece.rotation.y = SWAY_RAD * eased * sin(_swayed_s * SWAY_RAD_PER_S)


func _write() -> void:
	var was_theirs: bool = _is_theirs
	_is_theirs = _economy.has_cosmetic(cosmetic)
	var is_earned: bool = not cosmetic.unlock_hint.is_empty()
	_price.text = "?" if is_earned else Coins.text(cosmetic.cost)
	_price.modulate = BroomStand.TOO_MUCH
	_price.visible = not _is_theirs
	_mark.text = "" if not _is_theirs else ("EM USO" if is_worn else "DE VOCÊS")
	if _is_theirs:
		point.offer_at_once("[{grab_interact}] %s %s" % ["Tirar" if is_worn else "Usar", _this()])
	elif is_earned:
		point.offer("%s: %s" % [cosmetic.display_name, cosmetic.unlock_hint], "")
	elif point.offer_purchase(_this(), cosmetic.cost):
		_price.modulate = BroomStand.AFFORDED
	if _is_theirs and not was_theirs:
		_stamp()


## "esta cartola", "este cone": the first word of the name, which ends in a when it is
## feminine.
func _this() -> String:
	var noun: String = cosmetic.display_name.get_slice(" ", 0).to_lower()
	return ("esta " if noun.ends_with("a") else "este ") + noun


func _stamp() -> void:
	_mark.scale = Vector3.ONE * 2.6
	create_tween().tween_property(_mark, ^"scale", Vector3.ONE, SLAM_S).set_trans(
			Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_audio.play_at(&"stamp", global_position)
