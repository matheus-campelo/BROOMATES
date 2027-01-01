class_name SharedCrate
extends RigidBody3D
## A crate that everybody in the room can carry, throw, stow and hoist. The host's
## physics moves it. A guest's copy goes where CrateSync brings it, or stays with the
## hands or the basket that keep it on that computer.
##
## Tree: SharedCrate (RigidBody3D, layers grabbable_loot and winch_target, group
##       grabbable) > CollisionShape3D, BoxMesh, PlateMesh, RingMesh, HookPoint (Marker3D)

## Put somewhere by the host instead of moving there.
signal placed(body: Node3D, at: Vector3, reason: BodySnapshot.Move)

## What an Ímã Caótico finds (CONTRACTS 7.9). Like the winch's, whoever takes a crate in
## hands or puts it in the basket takes it off this layer.
const METAL_LAYER_BIT: int = 1 << 10
## In the flags of a snapshot, above what any crate says there: the host had it in hands.
const HELD_BIT: int = 1 << 15
## 1/s: how fast one that was let go slides over to where the host has it.
const SETTLE_RATE: float = 10.0
## m/s along the ground, below which a crate blocks a walking wizard.
const SLIDE_SPEED: float = 1.0
## Nobody misses one from farther than this, and each costs draw calls.
const CRATE_SHOW_M: float = 90.0

## Peer id of whoever has it in hands and of who has its other end, 0 for nobody, and
## how fast it left the last hands. CrateSync keeps all three.
var holder: int = 0
var helper: int = 0
var launch: Vector3 = Vector3.ZERO
## Host only: how many times it was put somewhere.
var teleports: int = 0
## Why it was put there the last of those times.
var reason: BodySnapshot.Move = BodySnapshot.Move.LAID_OUT
## Guests only: the moment of the host's that this game has reached still has it in hands,
## even if whoever fell here has let go of it already. It moves as they carried it.
var is_carried_there: bool = false

## Guests only.
var _mirror: BodyMirror = null
var _shown_teleports: int = 0
var _apart: Vector3 = Vector3.ZERO


func _ready() -> void:
	MeshMerge.merge($Visual as Node3D, [], CRATE_SHOW_M)


func follow_host() -> void:
	_mirror = BodyMirror.new(self)


func to_bytes(time: float) -> PackedByteArray:
	return BodyMirror.snapshot_of(self, time,
			_flags() | (HELD_BIT if holder != 0 else 0), teleports, reason).to_bytes()


func receive(bytes: PackedByteArray, now: float) -> void:
	var snapshot: BodySnapshot = BodySnapshot.from_bytes(bytes)
	if _mirror.receive(snapshot, now):
		_hear_flags(snapshot.flags & ~HELD_BIT)


## The flags of a crate are its integrity in percent.
func _flags() -> int:
	return roundi(ItemWorth.integrity_of(self) * 100.0)


## Guests only: what is true of it right now, even in somebody's hands.
func _hear_flags(flags: int) -> void:
	ItemWorth.set_integrity(self, flags / 100.0)


## Guests only: what goes with the place where a loose one is shown.
func _show_flags(_flags_there: int) -> void:
	pass


## is_kept while hands or the basket of this computer hold it: they place it then.
func advance(now: float, delta: float, is_kept: bool) -> void:
	if is_kept:
		var elsewhere: BodySnapshot = _mirror.listen(now, delta)
		if elsewhere != null:
			is_carried_there = elsewhere.has_flag(HELD_BIT)
			_apart = global_position - elsewhere.position
			_shown_teleports = elsewhere.teleports
		return
	# Whoever let go of it left it to physics, which on this computer is the host's.
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	freeze = true
	var shown: BodySnapshot = _mirror.listen(now, delta)
	if shown == null:
		return
	is_carried_there = shown.has_flag(HELD_BIT)
	var is_placed: bool = shown.teleports != _shown_teleports
	_shown_teleports = shown.teleports
	_apart = Vector3.ZERO if is_placed else _apart * exp(-SETTLE_RATE * delta)
	shown.position += _apart
	_show_flags(shown.flags & ~HELD_BIT)
	_mirror.show(shown, delta)
	if is_placed:
		placed.emit(self, shown.position, shown.reason)


## Guests see crates late. On a conveyor a sliding crate would push the wizard from
## behind, but it still has to support whoever stands on it. During a tumble even
## contact from above can give the wizard the rising speed of the book they dropped.
func give_way_to(wizard: WizardPlayer) -> void:
	var is_sliding: bool = Vector2(linear_velocity.x, linear_velocity.z).length() > SLIDE_SPEED
	if wizard.is_tumbled() or (is_sliding and wizard.global_position.y < global_position.y):
		add_collision_exception_with(wizard)
	else:
		remove_collision_exception_with(wizard)
