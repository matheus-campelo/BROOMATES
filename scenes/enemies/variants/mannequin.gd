class_name Mannequin
extends BaseEnemy
## The shop mannequin (GDD 5.1, CONTRACTS 7.15): as still as in a window while any wizard has
## their eyes on it (HeadSight), and otherwise fast on its way to the back of whoever is
## nearest. There it grabs, and a moment later it throws.
##
## Tree: Mannequin (base_enemy.tscn, group mannequins too) > Visual (MannequinVisual) > Model

const REACH_M: float = 1.2
## What a guest sees of it is a tenth of a second old.
const HOLD_REACH_M: float = 1.6
## Long enough for a friend to look at it, which makes it let go.
const HOLD_S: float = 0.7
const HOLD_PUSH: float = 6.0
const BEHIND_M: float = 0.7
## Along the ground and up, in m/s.
const TOSS: Vector2 = Vector2(6.5, 5.5)
## How far that takes a wizard, who then slides on for a while.
const TOSS_M: float = 5.0
## Less than this below them, a floor is one that a wizard lands on.
const FLOOR_M: float = 2.5
const AT_POST_M: float = 0.8
## A new path only for a wizard who went this far.
const NEW_PATH_M: float = 0.3


func _physics_process(delta: float) -> void:
	super(delta)
	_hold_who_is_mine()


func advance(now: float, delta: float) -> void:
	super(now, delta)
	_hold_who_is_mine()


## It goes to nothing but wizards.
func hear_noise(_origin: Vector3, _loudness: float, _source_tag: StringName) -> void:
	pass


func _act() -> Vector3:
	if state == State.STUNNED:
		return super()
	if is_seen():
		push = Vector3.ZERO  # nor does the wind of a fan move it
		velocity.x = 0.0
		velocity.z = 0.0
		if state == State.ATTACK:
			_enter(State.CHASE)
		return Vector3.ZERO
	if state == State.ATTACK:
		if _state_s >= HOLD_S:
			_throw()
		return Vector3.ZERO
	if state == State.IDLE and _state_s < data.idle_s:
		return Vector3.ZERO
	if state == State.IDLE and _is_stranded():
		put(post)
	var prey: CharacterBody3D = EnemyPrey.nearest(get_tree(), post, data.patrol_m)
	if prey != null:
		return _stalk(prey)
	if state == State.PATROL:
		return super()
	if global_position.distance_to(post) > AT_POST_M:
		_go_to(post, data.patrol_mps, State.PATROL)
	elif state != State.IDLE:
		_enter(State.IDLE)
	return Vector3.ZERO


## Whoever it holds cannot free themselves by turning around: that takes a friend.
func is_seen() -> bool:
	var held: CharacterBody3D = _held() if state == State.ATTACK else null
	return get_tree().get_nodes_in_group(&"players").any(func(wizard: CharacterBody3D) -> bool:
		return wizard != held and HeadSight.sees(wizard, self))


func _held() -> CharacterBody3D:
	return EnemyPrey.nearest(get_tree(), global_position, HOLD_REACH_M)


func _stalk(prey: CharacterBody3D) -> Vector3:
	var way: Vector3 = prey.global_position - global_position
	if _has_in_reach(prey, REACH_M):
		rotation.y = atan2(-way.x, -way.z)
		velocity.x = 0.0
		velocity.z = 0.0
		_enter(State.ATTACK)
		return Vector3.ZERO
	var back: Vector3 = prey.global_position - HeadSight.facing_of(prey) * BEHIND_M
	if state != State.CHASE or back.distance_to(_agent.target_position) > NEW_PATH_M:
		_go_to(back, data.hurry_mps, State.CHASE)
	return Vector3.ZERO if _has_arrived() else _along() * _pace


func _has_in_reach(wizard: CharacterBody3D, reach_m: float) -> bool:
	return (wizard.global_position.distance_to(global_position) <= reach_m
			and WinchAim.is_free(get_world_3d(), global_position + Vector3.UP * height() * 0.5,
					HeadSight.eyes_of(wizard), wizard, WinchAim.WALL_LAYER_BIT))


## Straight ahead, or back towards its post where that would be over an edge.
func _throw() -> void:
	var prey: CharacterBody3D = _held()
	if prey != null:
		var way: Vector3 = -global_basis.z
		var landing: Vector3 = prey.global_position + way * TOSS_M
		if WinchAim.is_free(get_world_3d(), landing + Vector3.UP, landing + Vector3.DOWN * FLOOR_M,
				self, WinchAim.WALL_LAYER_BIT):
			way = ((post - global_position) * Vector3(1.0, 0.0, 1.0)).normalized()
		WeightPad.fling(prey, way * TOSS.x + Vector3.UP * TOSS.y)
	_enter(State.IDLE)


## Only the computer of a wizard can hold them, so each one holds its own.
func _hold_who_is_mine() -> void:
	if state != State.ATTACK:
		return
	var mine: WizardPlayer = _held() as WizardPlayer
	if mine != null:
		var grip: Vector3 = global_position - global_basis.z * BEHIND_M - mine.global_position
		mine.velocity = Vector3(0.0, minf(mine.velocity.y, 0.0), 0.0)
		mine.air.push = (grip * Vector3(1.0, 0.0, 1.0) + global_basis.z * 0.01) * HOLD_PUSH
