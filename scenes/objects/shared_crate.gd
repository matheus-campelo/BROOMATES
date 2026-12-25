class_name SharedCrate
extends RigidBody3D
## A crate that everybody in the room can carry, throw, stow and hoist. The host's
## physics moves it. A guest's copy goes where CrateSync brings it, or stays with the
## hands or the basket that keep it on that computer.
##
## Tree: SharedCrate (RigidBody3D, layers grabbable_loot and winch_target, group
##       grabbable) > CollisionShape3D, BoxMesh, PlateMesh, RingMesh, HookPoint (Marker3D)

## Put somewhere by the host instead of moving there.
signal placed(at: Vector3)

## 1/s: how fast one that was let go slides over to where the host has it.
const SETTLE_RATE: float = 10.0

## Peer id of whoever has it in hands and of who has its other end, 0 for nobody, and
## how fast it left the last hands. CrateSync keeps all three.
var holder: int = 0
var helper: int = 0
var launch: Vector3 = Vector3.ZERO
## Host only: how many times it was put somewhere.
var teleports: int = 0

## Guests only.
var _mirror: BodyMirror = null
var _shown_teleports: int = 0
var _apart: Vector3 = Vector3.ZERO


func follow_host() -> void:
	_mirror = BodyMirror.new(self)


## The flags of a crate are its integrity in percent.
func to_bytes(time: float) -> PackedByteArray:
	return BodyMirror.snapshot_of(self, time, roundi(ItemWorth.integrity_of(self) * 100.0),
			teleports).to_bytes()


func receive(bytes: PackedByteArray, now: float) -> void:
	var snapshot: BodySnapshot = BodySnapshot.from_bytes(bytes)
	if _mirror.receive(snapshot, now):
		ItemWorth.set_integrity(self, snapshot.flags / 100.0)


## is_kept while hands or the basket of this computer hold it: they place it then.
func advance(now: float, delta: float, is_kept: bool) -> void:
	if is_kept:
		var elsewhere: BodySnapshot = _mirror.listen(now, delta)
		if elsewhere != null:
			_apart = global_position - elsewhere.position
			_shown_teleports = elsewhere.teleports
		return
	# Whoever let go of it left it to physics, which on this computer is the host's.
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	freeze = true
	var shown: BodySnapshot = _mirror.listen(now, delta)
	if shown == null:
		return
	var is_placed: bool = shown.teleports != _shown_teleports
	_shown_teleports = shown.teleports
	_apart = Vector3.ZERO if is_placed else _apart * exp(-SETTLE_RATE * delta)
	shown.position += _apart
	_mirror.show(shown, delta)
	if is_placed:
		placed.emit(shown.position)
