class_name WeightPlateDoor
extends Node3D
## The door that takes two (GDD 4.4): it opens with weight on both plates outside, a wizard
## or heavy loot on each, and shuts CLOSE_S after they are let go. The plate inside is the
## way out and works alone, so nobody stays locked in. The host weighs and keeps the time
## (PuzzleSync), and each computer moves its own leaf, which goes back up while something
## is under it.
##
## Tree: WeightPlateDoor (Node3D; outside is -Z)
##       |- Door (puzzle_weight_plate_door.glb, without its plate), Plate1..3 (the same,
##       |  without its door: 1 and 2 outside, 3 inside)
##       |- Trim (puzzle_weight_plate_door_trim.glb) > Surround (fills the rest of the way in),
##       |  Notice, Lamp (over one of the three dark ones of the door)
##       |- Frame (StaticBody3D, layers world_static and vision_occluder: posts, plates and
##       |  the surround)
##       |- Leaf (Shutter, the same layers; the DoorLeaf and the Notice go here) > NoteText
##       |- Doorway (Area3D, what the leaf would come down on)
##       '- Pad1..3 (WeightPad)

const CLOSE_S: float = 4.0
const TICK_S: float = 0.5
const SINK_M: float = 0.05
const SINK_S: float = 0.12
const SHOW_M: float = 60.0
## By bit, the pads in the order of the tree.
const BOTH_OUTSIDE: int = 0b011
const INSIDE: int = 0b100
## Where the model has its lamps, along X.
const LAMP_M: float = 0.42

@export var lamp_shut: Material
@export var lamp_closing: Material
@export var lamp_open: Material

## Which pads are down, as the host weighed them.
var pressed: int = 0
## Until it shuts.
var left_s: float = 0.0

var _plates: Array[Node3D] = []

@onready var _audio: AudioManagerNode = get_node(^"/root/AudioManager")
@onready var _lamp: MeshInstance3D = $Trim/Lamp
@onready var _leaf: Shutter = $Leaf
@onready var _doorway: Area3D = $Doorway
@onready var _pads: Array[WeightPad] = [$Pad1, $Pad2, $Pad3]


func _ready() -> void:
	for model: Node3D in [$Plate1, $Plate2, $Plate3]:
		_plates.append(_alone(model.get_node(^"WeightPlatePad") as Node3D, model))
	$Door/DoorLeaf.reparent(_leaf)
	$Trim/Notice.reparent(_leaf)
	MeshMerge.merge(_leaf, [], SHOW_M)
	var moving: Array[Node3D] = [_lamp]
	MeshMerge.merge(self, moving + _plates, SHOW_M)


func is_held() -> bool:
	return pressed & INSIDE != 0 or pressed & BOTH_OUTSIDE == BOTH_OUTSIDE


func is_open() -> bool:
	return _leaf.is_up()


## Shut, with one of the two in the room it closes and the other out of it. The room is the
## echo zone of the plate inside: a straight line between the two could miss the leaf and
## go through the wall beside it.
func stands_between(one: Vector3, other: Vector3) -> bool:
	if not _leaf.is_shut():
		return false
	var room: AcousticZone = AcousticZone.at(get_tree(), _pads[2].global_position)
	return room != null and room.holds(one) != room.holds(other)


## Host only: what pressed should be.
func weigh() -> int:
	var down: int = 0
	for index: int in _pads.size():
		down |= int(_pads[index].is_heavy()) << index
	return down


func show_state(new_pressed: int, new_left_s: float) -> void:
	for index: int in _plates.size():
		var is_down: bool = new_pressed & 1 << index != 0
		if is_down == (pressed & 1 << index != 0):
			continue
		_audio.play_at(&"weight_plate", _pads[index].global_position, 1.0, 1.0 if is_down else 0.8)
		create_tween().tween_property(_plates[index], ^"position:y",
				-SINK_M if is_down else 0.0, SINK_S)
	pressed = new_pressed
	left_s = new_left_s


## One physics tick, on every computer.
func run(delta: float) -> void:
	if is_held():
		left_s = CLOSE_S
	elif left_s > 0.0:
		var ticks: int = ceili(left_s / TICK_S)
		# Only the host's word shuts it: a guest's clock stops just short of it.
		left_s = maxf(left_s - delta, 0.0 if multiplayer.is_server() else delta)
		if ceili(left_s / TICK_S) < ticks:
			_audio.play_at(&"door_tick", _lamp.global_position, 1.0, 1.5 - 0.5 * left_s / CLOSE_S)
	_light()
	_leaf.move(left_s > 0.0 or _doorway.has_overlapping_bodies(), delta)


func _light() -> void:
	_lamp.position.x = -LAMP_M if is_held() else 0.0 if left_s > 0.0 else LAMP_M
	_lamp.material_override = lamp_open if is_held() else lamp_closing if left_s > 0.0 else lamp_shut
	_lamp.visible = is_held() or left_s <= 0.0 or fmod(left_s, TICK_S) > TICK_S * 0.4


## A piece of a model that moves by itself, drawn as one mesh.
func _alone(piece: Node3D, model: Node3D) -> Node3D:
	var mover: Node3D = Node3D.new()
	model.add_child(mover)
	piece.reparent(mover)
	MeshMerge.merge(mover, [], SHOW_M)
	return mover
