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
		show(shown, delta)
	return shown


## Only keeps up with the host, while something of this computer holds the body.
func listen(now: float, delta: float) -> BodySnapshot:
	return null if _buffer.is_empty() else _buffer.sample(now, delta)


## Puts the body there. Whoever reads its velocity finds the host's, before the next
## physics step and after it.
func show(there: BodySnapshot, delta: float) -> void:
	_body.global_transform = Transform3D(Basis(there.rotation), there.position)
	_body.linear_velocity = there.velocity
	# The step adds how fast a kinematic body moved to the velocity it was given, so the
	# server gets only what that lacks. The update comes first because a body that just
	# became kinematic is put there at once, and then the step sees no move.
	_body.force_update_transform()
	var before: Transform3D = PhysicsServer3D.body_get_state(
			_body.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM)
	PhysicsServer3D.body_set_state(_body.get_rid(), PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY,
			there.velocity - (there.position - before.origin) / delta)
