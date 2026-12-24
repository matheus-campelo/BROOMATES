class_name BodyMirror
extends RefCounted
## A guest's copy of a rigid body that only the host simulates: it goes where the
## host's snapshots say, and this computer's physics never moves it (CONTRACTS 7.1).

var _body: RigidBody3D
var _buffer: SnapshotBuffer = SnapshotBuffer.new()


func _init(body: RigidBody3D) -> void:
	_body = body
	_body.contact_monitor = false
	_body.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	_body.freeze = true


## The host's side: where the body is now.
static func snapshot_of(body: RigidBody3D, time: float, flags: int,
		teleports: int = 0) -> BodySnapshot:
	var snapshot: BodySnapshot = BodySnapshot.new()
	snapshot.time = time
	snapshot.position = body.global_position
	snapshot.rotation = body.global_basis.get_rotation_quaternion()
	snapshot.velocity = body.linear_velocity
	snapshot.flags = flags
	snapshot.teleports = teleports
	return snapshot


## False for what is no news: older than the newest snapshot, or not a body at all.
func receive(snapshot: BodySnapshot, now: float) -> bool:
	return snapshot != null and _buffer.push(snapshot, now)


## Moves the body and returns what it shows, or null before the first snapshot.
func advance(now: float, delta: float) -> BodySnapshot:
	var shown: BodySnapshot = listen(now, delta)
	if shown != null:
		_body.global_transform = Transform3D(Basis(shown.rotation), shown.position)
		_body.linear_velocity = shown.velocity
	return shown


## Only keeps up with the host, while something of this computer holds the body.
func listen(now: float, delta: float) -> BodySnapshot:
	return null if _buffer.is_empty() else _buffer.sample(now, delta)
