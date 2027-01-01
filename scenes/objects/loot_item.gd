class_name LootItem
extends SharedCrate
## A piece of loot, carried and stowed like any crate and sold at the end of the night
## (NightSale). Which one it is tonight, or none, comes from its data, shape and all, and its
## price from the route too. A hit above what the data bears takes integrity from it (GDD 3.3),
## and some do more than being sold (ItemUse): only the host judges both, and the others hear
## of them with the item's place (CONTRACTS 7.5).
##
## Tree: LootItem (RigidBody3D, layers grabbable_loot and winch_target, and metal_magnetic
##       when its data says so, group grabbable)
##       |- HookPoint (Marker3D)
##       '- the shape of its data (CollisionShape3D > its three looks (LootWear), and Use
##          (ItemUse) in the ones that do something)

## It broke a little, and is worth this much less. On every computer.
signal chipped(coins: int)
## Host only: see ItemUse, and whatever breaks is heard too.
signal noise_made(radius_m: float)
signal stunned(radius_m: float, seconds: float)

const GRABBABLE: StringName = &"grabbable"
## Set on the ones whose use takes the key of the throw. Hands read it.
const TOOL: StringName = &"tool"
## Integrity that each m/s above what it bears takes.
const LOSS_PER_MPS: float = 0.1
## What is put down on purpose has this long to reach the floor unharmed: from the height
## of the hands a small one lands at just over the 4 m/s that would break it.
const SOFT_S: float = 0.6
## From farther it is a few pixels, and ten of them cost a draw call for each color.
const SHOW_M: float = 60.0
## The flags: the integrity in the lowest 7 bits, then whether it is on, and in the high
## byte its place in NightPool.KINDS plus 1, or 0 for no item.
const PERCENT_BITS: int = 0x7F
const ON_BIT: int = 0x80
const KIND_SHIFT: int = 8

var data: ItemData = null
## Host only: the peer id of whoever had it in hands last, 0 for nobody tonight.
var last_holder: int = 0
## RouteChoice.tonight, which LootSync brings.
var route: RouteModifierData = RouteModifierData.new():
	set(value):
		route = value
		_price()

var _shape: Node3D = null
var _use: ItemUse = null
var _wear: LootWear = null
var _worth: int = 0
var _was_on: bool = false
var _hits: FragileHits = null
var _soft_left_s: float = 0.0

@onready var _layer: int = collision_layer


func _ready() -> void:
	dress(null)


## Turns it into that item, or into none, which nobody sees, takes or hits.
func dress(new_data: ItemData) -> void:
	if _shape != null:
		_shape.free()
	_shape = null
	_use = null
	_was_on = false
	data = new_data
	visible = data != null
	collision_layer = _layer if data != null else 0
	if data != null and data.is_metal:
		collision_layer |= METAL_LAYER_BIT
	freeze = data == null or _mirror != null
	set_meta(TOOL, false)
	if data == null:
		remove_from_group(GRABBABLE)
		return
	add_to_group(GRABBABLE)
	_shape = data.mesh_scene.instantiate() as Node3D
	_wear = LootWear.new()
	_wear.join(_shape, SHOW_M)
	_use = _shape.get_node_or_null(^"Use") as ItemUse
	if _use != null:
		for part: Node in _use.get_children():
			if part is Node3D:
				_wear.join(part as Node3D, SHOW_M)
		_use.body = self
		_use.data = data
		_use.noise_made.connect(noise_made.emit)
		_use.stunned.connect(stunned.emit)
	add_child(_shape)
	mass = data.weight_kg / BroomCargo.CARGO_KG_PER_MASS
	set_meta(&"heavy", data.requires_two_hands)
	_price()
	if multiplayer.is_server():
		_hits = FragileHits.new(data.impact_damage_speed)
		_hits.hit.connect(_on_hit)


func _physics_process(delta: float) -> void:
	if data == null:
		return
	if _hits != null:
		_soft_left_s -= delta
		last_holder = holder if holder != 0 else last_holder
		var loose: Array[Node] = []
		if is_in_group(GRABBABLE):
			loose.append(self)
		_hits.poll(loose)
	_wear.show_integrity(ItemWorth.integrity_of(self))
	var is_whole: bool = ItemWorth.integrity_of(self) > 0.0
	if _use != null:
		if multiplayer.is_server():
			_use.run(delta)
			_use.is_on = _use.is_on and is_whole
		set_meta(TOOL, is_whole and not _use.words.is_empty())
	_notice_loss()


## A new price is not a loss, so nobody sees coins fly off.
func _price() -> void:
	if data != null:
		set_meta(&"score_value", roundi(data.base_value * route.loot_value_mult))
	set_meta(ItemWorth.STURDINESS, route.loot_integrity_mult)
	_worth = worth()


func worth() -> int:
	return 0 if data == null else ItemWorth.points_of(self)


## Host only: as good as new, for a new night.
func mend() -> void:
	last_holder = 0
	ItemWorth.set_integrity(self, 1.0)


## Host only: whoever has it in hands is about to put it down.
func soften() -> void:
	_soft_left_s = SOFT_S


## Host only: the key of whoever has it in hands.
func press(is_down: bool) -> void:
	if _use != null:
		_use.press(is_down)


## What the key of the throw does with it instead, or nothing.
func use_words() -> String:
	if not bool(get_meta(TOOL, false)):
		return ""
	return tr(_use.words_on if _use.is_on else _use.words).format({"coins": worth()})


## What is spent on purpose was not broken.
func _notice_loss() -> void:
	var is_on: bool = _use != null and _use.is_on
	var is_spent: bool = (is_on or _was_on) and _use.mode == ItemUse.Mode.HOLD
	var worth_now: int = worth()
	if worth_now < _worth and not is_spent:
		chipped.emit(_worth - worth_now)
	_worth = worth_now
	_was_on = is_on


func _on_hit(_at: Vector3, change: Vector3) -> void:
	if _soft_left_s > 0.0:
		return
	ItemWorth.wear(self, (change.length() - data.impact_damage_speed) * LOSS_PER_MPS)
	noise_made.emit(data.noise_on_break)


func _flags() -> int:
	return (super() | (ON_BIT if _use != null and _use.is_on else 0)
			| NightPool.KINDS.find(data) + 1 << KIND_SHIFT)


func _hear_flags(flags: int) -> void:
	super(flags & PERCENT_BITS)
	if _use != null and flags >> KIND_SHIFT == NightPool.KINDS.find(data) + 1:
		_use.is_on = flags & ON_BIT != 0


func _show_flags(flags_there: int) -> void:
	var kind: int = (flags_there >> KIND_SHIFT) - 1
	var told: ItemData = NightPool.KINDS[kind] if kind >= 0 else null
	if told != data:
		dress(told)
