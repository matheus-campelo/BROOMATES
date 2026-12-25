class_name Winch
extends Node3D
## The winch on the broom's nose (GDD 3.2): it shoots a hook, and what the hook holds
## hangs from a spring (WinchSpring). The rope is one mesh from the muzzle to the hook
## and never a chain of bodies. The host flies the hook and pulls; a guest's winch
## shows what BroomSync brings.
##
## Tree: Broom > Winch (Node3D, winch.tscn)
##       |- Drum (Node3D) > meshes; Bracket meshes
##       |- Muzzle (Marker3D)
##       |- Rope (MeshInstance3D, a cylinder one metre long)
##       |- Hook (Node3D) > meshes, pointing down
##       '- WinchSight (Node3D)

signal fired
signal caught
signal let_go
signal stowed

enum State { STOWED, OUT, CAUGHT, BACK }

const HOOK_SPEED: float = 26.0
const HOIST_SPEED: float = 4.0
## Past the reach: how far a load may run before the hook slips off.
const SLACK_M: float = 4.0
const EYE_HEIGHT_M: float = 1.4
const DRUM_RADIUS_M: float = 0.1

var _state: State = State.STOWED
var _target: PhysicsBody3D = null
var _aim: Vector3 = Vector3.FORWARD
## Null while it holds a wizard, who comes up on a rope that gets shorter.
var _spring: WinchSpring = null
var _hoist_m: float = 0.0
## Guests only.
var _buffer: SnapshotBuffer = SnapshotBuffer.new()

@onready var _broom: Broom = get_parent() as Broom
@onready var _muzzle: Marker3D = $Muzzle
@onready var _rope: MeshInstance3D = $Rope
@onready var _hook: Node3D = $Hook
@onready var _drum: Node3D = $Drum
@onready var _sight: WinchSight = $WinchSight


func _ready() -> void:
	# The model's own hook and drum follow these two (RemoteTransform3D).
	MeshMerge.merge(self, [_rope, _hook, _drum, $Model/Hook, $Model/Drum])
	MeshMerge.merge(_hook)
	MeshMerge.merge(_drum)


func get_state() -> State: return _state
func get_hook_position() -> Vector3: return _hook.global_position
func get_muzzle_position() -> Vector3: return _muzzle.global_position
func get_sight() -> WinchSight: return _sight
func get_rope_length() -> float:
	return _hook.global_position.distance_to(_muzzle.global_position)


## What the hook holds; null on a guest's computer, which only sees the hook.
func get_load() -> PhysicsBody3D:
	return _target if _state == State.CAUGHT and _has_target() else null


## The part of a loose load that the broom carries, in kilograms of its mass.
func get_hanging_mass() -> float:
	return _spring.get_hanging_mass() if _spring != null else 0.0


## Where a wizard looks from.
static func eye_of(wizard: Node3D) -> Vector3:
	return wizard.global_position + Vector3.UP * EYE_HEIGHT_M


## The target a wizard with this eye and aim means, or null. Hovering as a crane there
## is nothing to aim: the hook drops from the nose.
func find_target(eye: Vector3, aim: Vector3) -> PhysicsBody3D:
	var muzzle: Vector3 = _muzzle.global_position
	if _broom.get_crane().is_on():
		return WinchAim.pick(get_world_3d(), muzzle, Vector3.DOWN, muzzle,
				_broom.data.winch_aim_cos)
	return WinchAim.pick(get_world_3d(), eye, aim, muzzle, _broom.data.winch_aim_cos)


## What the crane should bring the nose over, or null.
func find_below(radius_m: float) -> PhysicsBody3D:
	if _state != State.STOWED:
		return null
	return WinchAim.pick_below(get_world_3d(), _muzzle.global_position, radius_m)


## Shoots, or lets go of what it holds. False while the hook is on its way.
func use(eye: Vector3, aim: Vector3) -> bool:
	if _state == State.CAUGHT:
		_enter(State.BACK)
		return true
	if _state != State.STOWED:
		return false
	_target = find_target(eye, aim)
	_aim = Vector3.DOWN if _broom.get_crane().is_on() else aim
	_hook.global_position = _muzzle.global_position
	_enter(State.OUT)
	return true


func _physics_process(delta: float) -> void:
	match _state:
		State.OUT:
			_fly(delta)
		State.CAUGHT:
			_pull(delta)
		State.BACK:
			_come_back(delta)


func _process(_delta: float) -> void:
	_show_rope()


func _fly(delta: float) -> void:
	var from: Vector3 = _hook.global_position
	var step: float = HOOK_SPEED * delta
	var to: Vector3 = from + _aim * step
	var way: Vector3 = WinchAim.way_to(get_world_3d(), from, _target) if _has_target() else Vector3.INF
	if way.is_finite():
		to = from.move_toward(way, step)
		if to.is_equal_approx(way):
			_catch(_target)
			return
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			from, to, WinchAim.WALL_LAYER_BIT | WinchAim.TARGET_LAYER_BIT)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(ray)
	_hook.global_position = hit.get("position", to)
	if not hit.is_empty() and WinchAim.is_target(hit["collider"]):
		_catch(hit["collider"])
	elif not hit.is_empty() or get_rope_length() > WinchAim.REACH_M:
		_enter(State.BACK)


func _catch(body: PhysicsBody3D) -> void:
	_target = body
	_hook.global_position = WinchAim.hook_point(body)
	_hoist_m = get_rope_length()
	if not body is CharacterBody3D:
		_spring = WinchSpring.new(_broom, body, _hoist_m)
	_enter(State.CAUGHT)


func _pull(delta: float) -> void:
	if not _has_target() or get_rope_length() > WinchAim.REACH_M + SLACK_M:
		_enter(State.BACK)
		return
	if _spring == null:
		_hoist(delta)
		return
	_hook.global_position = WinchAim.hook_point(_target)
	_spring.pull(_muzzle.global_position, _hook.global_position, delta)


## RescueSync hangs the wizard from the hook, on every computer. With an edge between
## the broom and their feet they go straight up first, or the rope would drag them
## through it.
func _hoist(delta: float) -> void:
	var muzzle: Vector3 = _muzzle.global_position
	if not WinchAim.is_free(get_world_3d(), muzzle, _target.global_position, _target):
		_hook.global_position += Vector3.UP * HOIST_SPEED * delta
		_hoist_m = get_rope_length()
		return
	_hoist_m = maxf(_hoist_m - HOIST_SPEED * delta, 0.0)
	_hook.global_position = muzzle + (_hook.global_position - muzzle).limit_length(_hoist_m)


func _come_back(delta: float) -> void:
	_hook.global_position = _hook.global_position.move_toward(
			_muzzle.global_position, HOOK_SPEED * delta)
	if get_rope_length() < 0.05:
		_enter(State.STOWED)


func _enter(state: State) -> void:
	if state == _state:
		return
	var before: State = _state
	_state = state
	if before == State.CAUGHT:
		_spring = null
		let_go.emit()
	match state:
		State.OUT:
			fired.emit()
		State.CAUGHT:
			caught.emit()
		State.STOWED:
			_target = null
			stowed.emit()


## Not once somebody has it in hands, or in the basket.
func _has_target() -> bool:
	return is_instance_valid(_target) and WinchAim.is_target(_target)


## Host to guest: where the hook is, and what it does there.
func to_bytes(time: float) -> PackedByteArray:
	var place: BodySnapshot = BodySnapshot.new()
	place.time = time
	place.position = _hook.global_position
	place.flags = _state
	return place.to_bytes()


func receive(bytes: PackedByteArray, now: float) -> void:
	var place: BodySnapshot = BodySnapshot.from_bytes(bytes)
	if place != null:
		_buffer.push(place, now)


func advance(now: float, delta: float) -> void:
	if _buffer.is_empty():
		return
	var shown: BodySnapshot = _buffer.sample(now, delta)
	_hook.global_position = shown.position
	_enter(clampi(shown.flags, State.STOWED, State.BACK) as State)


## The rope is drawn every frame, because the broom under it is.
func _show_rope() -> void:
	var from: Vector3 = _muzzle.global_position
	if _state == State.STOWED:
		_hook.global_transform = _muzzle.global_transform
		_rope.visible = false
		return
	var rope: Vector3 = _hook.global_position - from
	var length: float = rope.length()
	_rope.visible = length > 0.02
	if not _rope.visible:
		return
	var pointing: Basis = Basis(Quaternion(Vector3.DOWN, rope / length))
	_hook.global_basis = pointing
	_rope.global_transform = Transform3D(
			pointing.scaled_local(Vector3(1.0, length, 1.0)), from + rope * 0.5)
	_drum.rotation.x = length / DRUM_RADIUS_M
