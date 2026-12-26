class_name LaunchSeesaw
extends Node3D
## Weight on its high end throws whoever stands on the low one to the landing by the high
## altar (GDD 4.4), hat and all, and nobody gets hurt. The host says when it tips
## (PuzzleSync) and throws, and it goes back once the high end is free.
##
## Tree: LaunchSeesaw (Node3D; it throws along -Z)
##       |- Visual (puzzle_launch_seesaw.glb) > Fulcrum
##       |- Board (Node3D on the axle, where the Plank of the model goes)
##       |- Base (StaticBody3D, layers world_static and vision_occluder)
##       '- Plank (StaticBody3D on the axle, layer trap_hazard)
##          '- CollisionShape3D, High and Low (WeightPad)

const TILT: float = 0.262  # 15 degrees: one end or the other is on the floor
const TIPPED_S: float = 1.2
const SWING_S: float = 0.7
## By then whatever it throws is off it, and the plank would only be in the way before.
const CLEAR_S: float = 0.1
## m/s, for a wizard: a good metre over the roof.
const RISE: float = 14.0
## m/s2, of a wizard.
const GRAVITY: float = 18.0
const SHOW_M: float = 60.0

var is_tipped: bool = false
## In the world, where whoever it throws comes down.
var landing: Vector3 = Vector3.ZERO

var _since_s: float = 0.0

@onready var _board: Node3D = $Board
@onready var _plank: StaticBody3D = $Plank
@onready var _solid: int = _plank.collision_layer
@onready var _high: WeightPad = $Plank/High
@onready var _low: WeightPad = $Plank/Low


func _ready() -> void:
	$Visual/Plank.reparent(_board)
	_board.rotation.x = TILT
	MeshMerge.merge(_board, [], SHOW_M)
	MeshMerge.merge($Visual as Node3D, [], SHOW_M)


## Host only, once a tick: what is_tipped should be.
func weigh(delta: float) -> bool:
	_since_s += delta
	return _high.is_heavy() or (is_tipped and _since_s < TIPPED_S)


func tip(will_be_tipped: bool) -> void:
	is_tipped = will_be_tipped
	_since_s = 0.0
	if is_tipped:
		_throw()
	_plank.rotation.x = -TILT if is_tipped else TILT
	_plank.collision_layer = 0
	# By the frame, a slow one would make it solid again with somebody still in its way.
	var swing: Tween = create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	swing.tween_property(_board, ^"rotation:x", _plank.rotation.x, SWING_S).set_trans(
			Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	swing.tween_callback(_plank.set_collision_layer.bind(_solid)).set_delay(CLEAR_S)


func _throw() -> void:
	for body: Node3D in _low.on_top():
		if body.is_in_group(&"players") and multiplayer.is_server():
			_throw_from_hands(body as CharacterBody3D)
		WeightPad.fling(body, _toss(body, body is CharacterBody3D))


## The book has to arrive too: let go in the fall it would drop back down, and whoever flies
## is faster and would push it past the roof.
func _throw_from_hands(wizard: CharacterBody3D) -> void:
	var hands: CarryHands = CarryHands.of(wizard)
	var held: RigidBody3D = hands.get_held_body()
	if held == null:
		return
	hands.release_held(_toss(held, false) * WeightPad.LOOSE_SHARE)
	held.add_collision_exception_with(wizard)
	wizard.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).tween_callback(
			held.remove_collision_exception_with.bind(wizard)).set_delay(TIPPED_S)


## What sends it from where it is to the landing. The air slows down a wizard who falls
## over by its own speed every second, and nothing else.
func _toss(body: Node3D, is_slowed: bool) -> Vector3:
	var way: Vector3 = landing - body.global_position
	var flight_s: float = (RISE + sqrt(maxf(RISE * RISE - 2.0 * GRAVITY * way.y, 0.0))) / GRAVITY
	return (way.slide(Vector3.UP) / (1.0 - exp(-flight_s) if is_slowed else flight_s)
			+ Vector3.UP * RISE)
