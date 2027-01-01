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
## does in CHASE and ATTACK, which nothing in here starts, and _move when it does not walk.

signal state_changed(state: State)

enum State { IDLE, PATROL, INVESTIGATE, CHASE, ATTACK, STUNNED }

const GROUP: StringName = &"enemies"
## In the flags of a snapshot: the state, the kind above it, and above both what only that
## kind has to say.
const KIND_SHIFT: int = 3
const MORE_SHIFT: int = 7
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
## Along the ground and up, in m/s: over the rim of a torn roof, and down through the hole.
const LEAP: Vector2 = Vector2(2.1, 6.0)
## Farther than this from its post, the end of its way home is somewhere else.
const STRANDED_M: float = 1.5
## Higher than this over where its path starts, it stands on something the path knows nothing of.
const PERCHED_M: float = 0.6
## What the wind of a fan (m/s2) makes of its speed: nobody walks against it.
const BLOWN_S: float = 0.45

@export var data: EnemyData

var state: State = State.IDLE
## Its place in EnemySync.KINDS.
var kind: int = 0
## Where its rounds start, and where it comes back to after a fall off the island.
var post: Vector3 = Vector3.ZERO
## m/s2, for one tick, like a wizard's (WizardAir).
var push: Vector3 = Vector3.ZERO

var _state_s: float = 0.0
var _pace: float = 0.0
var _stunned_s: float = 0.0
var _afloat_s: float = 0.0
var _teleports: int = 0
## Until the end of its first tick, the rooms of the last night are still in its way.
var _is_new: bool = true
var _detour: EnemyDetour = EnemyDetour.new()
## Only on a guest's computer.
var _buffer: SnapshotBuffer = SnapshotBuffer.new()

@onready var _agent: NavigationAgent3D = $NavigationAgent3D
@onready var _capsule: CapsuleShape3D = ($CollisionShape3D as CollisionShape3D).shape as CapsuleShape3D


func height() -> float:
	return _capsule.height


func _physics_process(delta: float) -> void:
	if _is_new:
		_is_new = false
		return
	_state_s += delta
	_stunned_s -= delta
	_afloat_s -= delta
	_move(_act() + push * BLOWN_S, delta)
	push = Vector3.ZERO
	if global_position.y < GreyboxArena.KILL_Y:
		put(post)


## Host only: on its feet, or falling.
func _move(way: Vector3, delta: float) -> void:
	_turn_to(way, delta)
	if is_on_floor():
		velocity.x = move_toward(velocity.x, way.x, MPS2 * delta)
		velocity.z = move_toward(velocity.z, way.z, MPS2 * delta)
		position.y += FLOOR_GAP_M
	velocity.y -= GRAVITY * (WizardAir.ADRIFT_GRAVITY if _afloat_s > 0.0 else 1.0) * delta
	move_and_slide()
	if not way.is_zero_approx():
		_meet_what_moves(way)


func _turn_to(way: Vector3, delta: float) -> void:
	if Vector2(way.x, way.z).length() > 0.01:
		rotation.y = rotate_toward(rotation.y, atan2(-way.x, -way.z), TURN_RAD_S * delta)


## Host only, once per tick: which way it wants to go along the ground, and how fast.
func _act() -> Vector3:
	match state:
		State.IDLE:
			if _state_s >= data.idle_s:
				if _is_stranded():
					put(post)
					return Vector3.ZERO
				var aside: Vector2 = Vector2.from_angle(randf() * TAU) * data.patrol_m * sqrt(randf())
				_go_to(post + Vector3(aside.x, 0.0, aside.y), data.patrol_mps, State.PATROL)
		State.PATROL, State.INVESTIGATE:
			if not _has_arrived() and _state_s < data.give_up_s:
				return _along() * _pace
			if _is_held_up():
				put(post)
			_enter(State.IDLE)
		State.STUNNED:
			if _stunned_s <= 0.0 and is_on_floor():
				_enter(State.IDLE)
	return Vector3.ZERO


## Where a spell puts it (SwapSpell), most roofs have no way down, and from a rack the path
## starts on the floor below. Asked only after the idle wait, so that the spell still buys the
## wizard that long.
func _is_stranded() -> bool:
	var way: PackedVector3Array = NavigationServer3D.map_get_path(
			_agent.get_navigation_map(), global_position, post, true)
	return not way.is_empty() and (global_position.y - way[0].y > PERCHED_M
			or way[-1].distance_to(post) > STRANDED_M)


## Asked where a walk ends, for whoever only learns there that it cannot get on.
func _is_held_up() -> bool:
	return false


## Host only: near enough, in front of it, and with no wall in between.
func _sees(body: PhysicsBody3D) -> bool:
	var eye: Vector3 = global_position + Vector3.UP * height()
	var way: Vector3 = AimRing.middle_of(body) - eye
	var ahead: float = (-global_basis.z).dot((way * Vector3(1.0, 0.0, 1.0)).normalized())
	return (way.length() <= data.sight_m and ahead >= cos(deg_to_rad(data.sight_deg * 0.5))
			and WinchAim.is_free(get_world_3d(), eye, eye + way, body, WinchAim.WALL_LAYER_BIT))


## Which way its path goes on from here.
func _along() -> Vector3:
	var way: Vector3 = _agent.get_next_path_position() - global_position
	way = (way * Vector3(1.0, 0.0, 1.0)).normalized()
	_agent.path_desired_distance = TAKEN_CORNER_M if _detour.is_needed(way) else CORNER_M
	return _detour.past(way, get_physics_process_delta_time())


## Where its path goes on over a NavigationLink3D, which only leads down.
func _leap(link: Dictionary) -> void:
	var way: Vector3 = link["link_exit_position"] as Vector3 - global_position
	velocity = way.slide(Vector3.UP).normalized() * LEAP.x + Vector3.UP * LEAP.y


## The agent alone would never say so of a place just within its target_desired_distance of the
## end of the path, and the enemy would hover there.
func _has_arrived() -> bool:
	return (_agent.is_navigation_finished()
			or global_position.distance_to(_agent.get_final_position()) < CORNER_M)


## Loot, crates and carts go ahead of it, not aside: between two shelves a big one would jam.
## None of it breaks, or that noise would call back whoever made it.
func _meet_what_moves(way: Vector3) -> void:
	way = way.normalized()
	_detour.from_wizard = Vector3.ZERO
	for index: int in get_slide_collision_count():
		var hit: KinematicCollision3D = get_slide_collision(index)
		for contact: int in hit.get_collision_count():
			if hit.get_collider(contact) is WizardPlayer:
				_detour.from_wizard = hit.get_normal(contact)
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
	_detour.start()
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
	BodyJump.to(self, place)
	_stunned_s = 0.0
	_afloat_s = 0.0
	_teleports = (_teleports + 1) % 256
	_enter(State.IDLE)


func _enter(next: State) -> void:
	_state_s = 0.0
	if next != state:
		state = next
		state_changed.emit(state)


func to_bytes(time: float) -> PackedByteArray:
	return BodySnapshot.of(self, velocity, time,
			state | kind << KIND_SHIFT | _flags() << MORE_SHIFT, _teleports).to_bytes()


static func kind_in(flags: int) -> int:
	return flags >> KIND_SHIFT & (1 << MORE_SHIFT - KIND_SHIFT) - 1


## What else everybody has to know of this kind, in 9 bits.
func _flags() -> int:
	return 0


## Only on a guest's computer.
func _hear_flags(_flags_there: int) -> void:
	pass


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
	_hear_flags(shown.flags >> MORE_SHIFT)
