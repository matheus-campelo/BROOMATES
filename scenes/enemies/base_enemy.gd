class_name BaseEnemy
extends CharacterBody3D
## What every enemy shares (GDD 5, CONTRACTS 7.15): it goes on rounds about its post and to
## whatever made a noise, and a knock, a stun or a spell leaves it helpless for a while. The
## host moves it. On a guest's computer it goes where the snapshots say.
##
## Tree: BaseEnemy (CharacterBody3D, layer enemy, groups enemies and noise_listeners)
##       |- CollisionShape3D (a capsule, with the feet at the origin)
##       |- Visual (Node3D: a variant puts its model in here)
##       '- NavigationAgent3D
## A variant inherits this scene with an EnemyData of its own and overrides _act for what it
## does in CHASE and ATTACK, which nothing in here starts.

signal state_changed(state: State)

enum State { IDLE, PATROL, INVESTIGATE, CHASE, ATTACK, STUNNED }

const GROUP: StringName = &"enemies"
## A state fits in the flags of a snapshot below the kind.
const KIND_SHIFT: int = 3
## A wizard's (WizardPlayer), so that a push sends both as far.
const GRAVITY: float = 18.0
const MPS2: float = 20.0
const TURN_RAD_S: float = 8.0
const SHOVE_MPS: float = 2.5
## Up before each step, and down again with its weight. Now and then Jolt takes the floor for a
## wall, and the enemy would stand there with nothing in front of it.
const FLOOR_GAP_M: float = 0.001
## How near a corner of its path it turns to the next one: sooner, it would cut the corner of a
## footbridge through the void, but it never gets that near to one where a wizard stands.
const CORNER_M: float = 0.4
const TAKEN_CORNER_M: float = 0.8
## How long it tries one side of whoever is in its way before the other: the nearer one may
## end at a wall.
const SIDE_S: float = 2.0

@export var data: EnemyData

var state: State = State.IDLE
## Its place in EnemySync.KINDS.
var kind: int = 0
## Where its rounds start, and where it comes back to after a fall off the island.
var post: Vector3 = Vector3.ZERO

var _state_s: float = 0.0
var _pace: float = 0.0
var _stunned_s: float = 0.0
var _afloat_s: float = 0.0
var _teleports: int = 0
var _was_put: bool = false
## The way away from the wizard it touches, if any, by which side it goes past, and since when.
var _from_wizard: Vector3 = Vector3.ZERO
var _side: float = 1.0
var _blocked_s: float = 0.0
## Only on a guest's computer.
var _buffer: SnapshotBuffer = SnapshotBuffer.new()

@onready var _agent: NavigationAgent3D = $NavigationAgent3D
@onready var _capsule: CapsuleShape3D = ($CollisionShape3D as CollisionShape3D).shape as CapsuleShape3D


func height() -> float:
	return _capsule.height


func _physics_process(delta: float) -> void:
	if _was_put:
		_was_put = false
		return  # whoever it traded places with leaves this one at the end of the tick
	_state_s += delta
	_stunned_s -= delta
	_afloat_s -= delta
	var way: Vector3 = _act()
	if is_on_floor():
		velocity.x = move_toward(velocity.x, way.x, MPS2 * delta)
		velocity.z = move_toward(velocity.z, way.z, MPS2 * delta)
	if not way.is_zero_approx():
		rotation.y = rotate_toward(rotation.y, atan2(-way.x, -way.z), TURN_RAD_S * delta)
	if is_on_floor():
		position.y += FLOOR_GAP_M
	velocity.y -= GRAVITY * (WizardAir.ADRIFT_GRAVITY if _afloat_s > 0.0 else 1.0) * delta
	move_and_slide()
	if not way.is_zero_approx():
		_meet_what_moves(way)
	if global_position.y < GreyboxArena.KILL_Y:
		put(post)


## Host only, once per tick: which way it wants to go along the ground, and how fast.
func _act() -> Vector3:
	match state:
		State.IDLE:
			if _state_s >= data.idle_s:
				var aside: Vector2 = Vector2.from_angle(randf() * TAU) * data.patrol_m * sqrt(randf())
				_go_to(post + Vector3(aside.x, 0.0, aside.y), data.patrol_mps, State.PATROL)
		State.PATROL, State.INVESTIGATE:
			if not _has_arrived() and _state_s < data.give_up_s:
				return _past_who_is_there(_agent.get_next_path_position() - global_position) * _pace
			_enter(State.IDLE)
		State.STUNNED:
			if _stunned_s <= 0.0 and is_on_floor():
				_enter(State.IDLE)
	return Vector3.ZERO


## The agent alone would never say so of a place just within its target_desired_distance of the
## end of the path, and the enemy would hover there.
func _has_arrived() -> bool:
	return (_agent.is_navigation_finished()
			or global_position.distance_to(_agent.get_final_position()) < CORNER_M)


## Its path goes around the island, but not around a wizard: it walks along whoever it touches,
## first by the side that is nearer to where it goes. Enemies walk through one another, or two
## that meet in a doorway would keep each other there.
func _past_who_is_there(way: Vector3) -> Vector3:
	way = (way * Vector3(1.0, 0.0, 1.0)).normalized()
	var is_blocked: bool = way.dot(_from_wizard) < 0.0
	_agent.path_desired_distance = TAKEN_CORNER_M if is_blocked else CORNER_M
	if not is_blocked:
		return way
	var along: Vector3 = _from_wizard.cross(Vector3.UP).normalized()
	if _blocked_s <= 0.0:
		_side = 1.0 if along.dot(way) >= 0.0 else -1.0
	_blocked_s += get_physics_process_delta_time()
	if _blocked_s > SIDE_S:
		_blocked_s = 0.001
		_side = -_side
	return (along * _side - _from_wizard * 0.4).normalized()  # leaning on it, or it lets go at once


## Loot, crates and carts go ahead of it, not aside: between two shelves a big one would jam.
## None of it breaks, or that noise would call back whoever made it.
func _meet_what_moves(way: Vector3) -> void:
	way = way.normalized()
	_from_wizard = Vector3.ZERO
	for index: int in get_slide_collision_count():
		var hit: KinematicCollision3D = get_slide_collision(index)
		for contact: int in hit.get_collision_count():
			if hit.get_collider(contact) is WizardPlayer:
				_from_wizard = hit.get_normal(contact)
			var loose: SharedCrate = hit.get_collider(contact) as SharedCrate
			if loose == null:
				continue
			if loose is LootItem:
				(loose as LootItem).soften()
			loose.sleeping = false
			loose.linear_velocity += way * maxf(SHOVE_MPS - loose.linear_velocity.dot(way), 0.0)


## Out of reach, it goes as near as it can.
func _go_to(place: Vector3, pace: float, how: State) -> void:
	_agent.target_position = place
	_blocked_s = 0.0
	_pace = pace
	_enter(how)


## Host only (NoiseSystem): the last noise is the one it goes to, unless it is after somebody.
func hear_noise(origin: Vector3, loudness: float, _source_tag: StringName) -> void:
	if state in [State.IDLE, State.PATROL, State.INVESTIGATE]:
		_go_to(origin, lerpf(data.patrol_mps, data.hurry_mps, loudness), State.INVESTIGATE)


## Host only, like the rest that happens to it. The longest of two stuns counts.
func stun(seconds: float) -> void:
	_stunned_s = maxf(_stunned_s, seconds)
	_enter(State.STUNNED)


func knock_over(launch: Vector3) -> void:
	velocity = launch
	stun(data.knocked_s)


func float_up(speed: float, seconds: float) -> void:
	velocity.y = speed
	_afloat_s = seconds
	stun(seconds)


## Somewhere else at once, and standing.
func put(place: Vector3) -> void:
	global_position = place
	velocity = Vector3.ZERO
	_stunned_s = 0.0
	_afloat_s = 0.0
	_teleports = (_teleports + 1) % 256
	_was_put = true
	reset_physics_interpolation()
	_enter(State.IDLE)


func _enter(next: State) -> void:
	_state_s = 0.0
	if next != state:
		state = next
		state_changed.emit(state)


func to_bytes(time: float) -> PackedByteArray:
	return BodySnapshot.of(self, velocity, time, state | kind << KIND_SHIFT, _teleports).to_bytes()


## From now on only the snapshots move it.
func follow_host() -> void:
	set_physics_process(false)


func receive(snapshot: BodySnapshot, now: float) -> void:
	_buffer.push(snapshot, now)


func advance(now: float, delta: float) -> void:
	var shown: BodySnapshot = _buffer.sample(now, delta)
	global_transform = Transform3D(Basis(shown.rotation), shown.position)
	velocity = shown.velocity
	_enter((shown.flags & (1 << KIND_SHIFT) - 1) as State)
