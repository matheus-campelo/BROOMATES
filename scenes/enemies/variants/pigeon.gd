class_name Pigeon
extends BaseEnemy
## The giant mutant pigeon (GDD 5.1, CONTRACTS 7.15): it flies about its nest and dives at the
## loose hats, beards and glittering loot it sees, and sits on what it stole in the nest until
## somebody gets it out of there: with a push, with something thrown at it, or by climbing up
## and taking it. The Arcane Horn scares it away and the wind-up hen lures it, and either way
## it lets go. Its post is its nest.
##
## Tree: Pigeon (inherits base_enemy.tscn)
##       |- Visual (PigeonVisual) > enemy_pigeon.glb
##       |- Claws (PigeonClaws)
##       '- Hurt (Area3D, sees the layer 4) > CollisionShape3D

const GRAB_M: float = 0.9
const DIVE_S: float = 6.0
const AIR_MPS2: float = 40.0
const CORNER_IN_AIR_M: float = 0.4
const IN_PLACE_M: float = 0.1
## What moves faster than this gets away from it.
const STILL_MPS: float = 1.0
## How fast it comes down when it stops in mid-air.
const FLUTTER_MPS: float = 3.0
## Something thrown at it that is at least this fast knocks it over, and sends it off.
const HIT_MPS: float = 4.0
const HIT_TOSS: Vector3 = Vector3(0.0, 3.0, 0.0)
## How long it steals nothing: after it lost something, after the horn, and beside the hen.
const LOST_S: float = 6.0
const SCARED_S: float = 10.0
const LURED_S: float = 1.5
const FLEES_M: float = 12.0
## Half turns.
const FLEES_TURNED: Array[float] = [0.0, 0.25, -0.25, 0.5, -0.5, 0.75, -0.75, 1.0]
## It leaves the hen this much room.
const BESIDE_HEN_M: float = 2.5

## The places its way still goes through, and the last one before the end.
var _way: PackedVector3Array = []
var _door: Vector3 = Vector3.ZERO
var _prey: RigidBody3D = null
var _rest_s: float = 0.0

@onready var _claws: PigeonClaws = $Claws
@onready var _air: FlightPath = $"../Air"
@onready var _audio: AudioManagerNode = get_node(^"/root/AudioManager")


func _ready() -> void:
	state_changed.connect(_sound)
	($Hurt as Area3D).body_entered.connect(_on_hurt)


func _act() -> Vector3:
	_rest_s -= get_physics_process_delta_time()
	if state in [State.IDLE, State.PATROL] and _rest_s <= 0.0:
		_prey = _find_prey()
		if _prey != null:
			_go_to(_prey.global_position, data.hurry_mps, State.CHASE)
	match state:
		State.CHASE:
			return _dive()
		State.ATTACK:
			return _keep_it()
	return super()


func _find_prey() -> RigidBody3D:
	for body: Node in (get_tree().get_nodes_in_group(&"detached_cosmetic")
			+ get_tree().get_nodes_in_group(LootItem.GRABBABLE)):
		var loose: RigidBody3D = body as RigidBody3D
		if (PigeonClaws.wants(loose) and loose.linear_velocity.length() < STILL_MPS
				and _sees(loose) and not _is_stolen(loose)):
			return loose
	return null


## Not by the pigeons themselves: a script that names itself, in a scene that another script
## preloads, keeps every resource of the game when it closes.
func _is_stolen(body: RigidBody3D) -> bool:
	return get_tree().get_nodes_in_group(PigeonClaws.GROUP).any(func(claws: Node) -> bool:
		return (claws as PigeonClaws).has(body))


## Around what is in its way, and then straight at it.
func _dive() -> Vector3:
	if (not is_instance_valid(_prey) or not PigeonClaws.wants(_prey) or _is_stolen(_prey)
			or _state_s > DIVE_S):
		_stop(LURED_S)
		return Vector3.ZERO
	var way: Vector3 = _prey.global_position - global_position
	if way.length() < GRAB_M:
		_claws.take(_prey)
		_go_to(post, data.patrol_mps, State.ATTACK)
		return Vector3.ZERO
	if not _has_arrived() and test_move(global_transform, way - way.normalized() * GRAB_M):
		return _along() * _pace
	return way.normalized() * data.hurry_mps


## Home with it, and there it sits on it, facing whoever comes for it.
func _keep_it() -> Vector3:
	if not _claws.is_full():
		_stop(LOST_S)
	elif not _has_arrived():
		if _state_s > data.give_up_s:
			_stop(LOST_S)
		return _along() * _pace
	elif global_position.distance_to(post) > GRAB_M:
		_stop(LOST_S)  # no way leads home from here
	else:
		_turn_to(_door - global_position, get_physics_process_delta_time())
	return Vector3.ZERO


func _stop(rest_s: float) -> void:
	_claws.let_go()
	_rest_s = maxf(_rest_s, rest_s)
	_enter(State.IDLE)


func _go_to(place: Vector3, pace: float, how: State) -> void:
	if how in [State.PATROL, State.INVESTIGATE]:
		_way = _air.to_floor(global_position, place)
	else:
		_way = _hop_to(place)
		if _way.is_empty():
			_way = _air.to_place(global_position, place)
	_door = _way[-2] if _way.size() > 1 else global_position
	_pace = pace
	_enter(how)


## Up, straight over the shelves and down again, or up on the way. Empty when neither is free.
func _hop_to(place: Vector3) -> PackedVector3Array:
	var top: float = maxf(global_position.y, place.y) + FlightPath.OVER_M
	var over: Vector3 = Vector3(place.x, top, place.z)
	var up: Vector3 = Vector3(global_position.x, top, global_position.z)
	for way: PackedVector3Array in [[up, over, place], [over, place]] as Array[PackedVector3Array]:
		if _is_free(way):
			return way
	return []


func _is_free(way: PackedVector3Array) -> bool:
	var from: Vector3 = global_position
	for corner: Vector3 in way:
		var short: Vector3 = (from - corner).limit_length(IN_PLACE_M)  # or the floor there is in it
		if test_move(Transform3D(global_basis, from), corner + short - from):
			return false
		from = corner
	return true


func _has_arrived() -> bool:
	return _way.is_empty()


## It flies: the ground's paths, and where it sits on a shelf, say nothing about it.
func _is_stranded() -> bool:
	return false


## With no way home from a roof, or held up by the roof that is in its way.
func _is_held_up() -> bool:
	return not _has_arrived() or _air.to_floor(global_position, post).is_empty()


func _along() -> Vector3:
	while not _way.is_empty() and global_position.distance_to(_way[0]) < (
			CORNER_IN_AIR_M if _way.size() > 1 else IN_PLACE_M):
		_way.remove_at(0)
	return Vector3.ZERO if _way.is_empty() else ((_way[0] - global_position) * 4.0).limit_length(1.0)


func _move(way: Vector3, delta: float) -> void:
	var is_flying: bool = not state in [State.IDLE, State.STUNNED]
	motion_mode = MOTION_MODE_FLOATING if is_flying else MOTION_MODE_GROUNDED
	if is_flying:
		velocity = velocity.move_toward(way, AIR_MPS2 * delta)
		_turn_to(way, delta)
		move_and_slide()
		return
	super(way, delta)
	if state == State.IDLE:
		velocity.y = maxf(velocity.y, -FLUTTER_MPS)


## Of all the noises only these two mean anything to it.
func hear_noise(origin: Vector3, _loudness: float, source_tag: StringName) -> void:
	if state == State.STUNNED or not source_tag in [&"bait", &"horn"]:
		return
	_claws.let_go()
	if source_tag == &"horn":
		_rest_s = SCARED_S
		_flee(origin)
		return
	_rest_s = maxf(_rest_s, LURED_S)
	if global_position.distance_to(origin) > BESIDE_HEN_M:
		_go_to(origin, data.hurry_mps, State.INVESTIGATE)


## Straight away from there, or as near to it as a wall behind it allows.
func _flee(origin: Vector3) -> void:
	var away: Vector3 = ((global_position - origin) * Vector3(1.0, 0.0, 1.0)).normalized() * FLEES_M
	for turn: float in FLEES_TURNED:
		_go_to(global_position + away.rotated(Vector3.UP, turn * PI), data.hurry_mps, State.PATROL)
		if not _has_arrived():
			return


func stun(seconds: float) -> void:
	_claws.let_go()
	_rest_s = maxf(_rest_s, seconds + LURED_S)
	super(seconds)


func put(place: Vector3) -> void:
	_claws.let_go()
	super(place)


func _flags() -> int:
	return _claws.code


func _hear_flags(flags_there: int) -> void:
	_claws.hear(flags_there)


## Host only: only the host's loot is not frozen in mid-air.
func _on_hurt(body: Node3D) -> void:
	var thrown: RigidBody3D = body as RigidBody3D
	if (is_physics_processing() and not _claws.has(thrown)
			and thrown.linear_velocity.length() > HIT_MPS):
		knock_over(thrown.linear_velocity * 0.5 + HIT_TOSS)


func _sound(now: State) -> void:
	if now == State.CHASE:
		_audio.play_at(&"pigeon_dive", global_position)
	elif now == State.ATTACK:
		_audio.play_at(&"pigeon_steal", global_position)
