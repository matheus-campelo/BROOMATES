class_name SpringMine
extends SharedCrate
## Throws whatever steps on it in an arc along its -Z (GDD 5.2): the plate goes down with a
## click, the spring lets go, and a few seconds later it is set again. It travels with the
## crates (CONTRACTS 7.5), but no hands or hook take it. Only an Ímã Caótico moves it, and
## it stays upright. The host throws, except the hats, which each computer throws its own.
##
## Tree: SpringMine (RigidBody3D, layers trap_hazard and metal_magnetic, group mines)
##       |- CollisionShape3D
##       |- Visual (trap_spring_mine.glb) > MineBase, MineSpring and Plate (Node3D, where the
##       |  MinePad of the model goes)
##       '- Trigger (Area3D, sees the layers 2 to 6) > CollisionShape3D

signal sprung

enum State { SET, PRESSED, SPRUNG }

const PRESS_S: float = 0.15
const SPRUNG_S: float = 4.0
## m/s, for a wizard: over a shelf's foot but not over the shelf, and gone before the spring
## is set again.
const TOSS: Vector3 = Vector3(0.0, 9.0, -5.0)
## Loose things fall at 9.8 m/s2 and wizards at 18: this gives both the same arc.
const LOOSE_SHARE: float = 0.74
const SPRING_TOP_M: float = 0.37
const PRESSED_STRETCH: float = 0.7
const SPRUNG_STRETCH: float = 2.8
const SHOW_M: float = 60.0
## Over the floor. Like a crate's, its origin is its middle: an Ímã Caótico looks for that.
const MIDDLE_M: float = 0.22
const LAYER: int = 7

var state: State = State.SET

var _left_s: float = 0.0
var _stretch: float = 1.0:
	set(value):
		_stretch = value
		_spring.scale.y = value
		_plate.position.y = SPRING_TOP_M * (value - 1.0)

@onready var _spring: MeshInstance3D = $Visual/MineSpring
@onready var _plate: Node3D = $Visual/Plate
@onready var _trigger: Area3D = $Trigger


func _ready() -> void:
	$Visual/MinePad.reparent(_plate)
	MeshMerge.merge(_plate, [], SHOW_M)
	MeshMerge.merge($Visual as Node3D, [_spring, _plate], SHOW_M)


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	_left_s -= delta
	if _left_s > 0.0:
		return
	if state == State.PRESSED:
		_go_to(State.SPRUNG)
		_left_s = SPRUNG_S
	elif state == State.SPRUNG:
		_go_to(State.SET)
	elif not _on_top().is_empty():
		_go_to(State.PRESSED)
		_left_s = PRESS_S


func _flags() -> int:
	return state


func _hear_flags(flags: int) -> void:
	if flags != state:
		_go_to(flags as State)


func _go_to(next: State) -> void:
	state = next
	var tween: Tween = create_tween()
	if state == State.PRESSED:
		# Or whoever walked up from behind would hit the mine itself instead of flying over it.
		set_collision_layer_value(LAYER, false)
		tween.tween_property(self, ^"_stretch", PRESSED_STRETCH, PRESS_S * 0.6)
	elif state == State.SPRUNG:
		tween.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		tween.tween_property(self, ^"_stretch", SPRUNG_STRETCH, 0.9)
		tween.tween_callback(set_collision_layer_value.bind(LAYER, true))
		_throw()
		sprung.emit()
	else:
		tween.tween_property(self, ^"_stretch", 1.0, 0.25)


func _throw() -> void:
	var toss: Vector3 = global_basis * TOSS
	for body: Node3D in _on_top():
		if body is RigidBody3D and (body is DetachedProp or multiplayer.is_server()):
			(body as RigidBody3D).linear_velocity = toss * LOOSE_SHARE
		elif body.is_in_group(&"players") and multiplayer.is_server():
			SpellEffect.knock_over(body as CharacterBody3D, toss)


## Whatever is held or moored stays where it is.
func _on_top() -> Array[Node3D]:
	return _trigger.get_overlapping_bodies().filter(func(body: Node3D) -> bool:
		return not (body is RigidBody3D and (body as RigidBody3D).freeze))
