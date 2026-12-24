class_name FragileHits
extends RefCounted
## Tells when a loose crate hits something hard. It reads how each one moves and what it
## touches, so it works the same for a guest, whose copies never collide (CONTRACTS 7.5).

## Where they touched, and the velocity that the crate won or lost there.
signal hit(at: Vector3, change: Vector3)

## A hit takes this long: a corner touches before the rest does, and a guest's copy moves
## in straight lines from one snapshot to the next.
const HIT_TICKS: int = 3
## A crate that hits with a corner first falls flat right after: that is one hit.
const QUIET_TICKS: int = 8
## The line between the last snapshot before a hit and the first one after it can turn
## back this far from what was hit.
const TOUCH_M: float = 0.3
## How much of the change has to point away from what was hit; the rest is friction.
const PUSH_DOT: float = 0.6
## Nothing moves this fast: it was put somewhere else.
const JUMP_SPEED: float = 40.0

var _min_speed: float
## By instance id of the body.
var _tracks: Dictionary[int, Track] = {}


class Track:
	var velocities: PackedVector3Array = []
	var quiet: int = 0


func _init(min_speed: float) -> void:
	_min_speed = min_speed


## Once per physics tick, with every body that nobody holds. One in the basket is still
## among them, without collision.
func poll(bodies: Array[Node]) -> void:
	var loose: Dictionary[int, Track] = {}
	for node: Node in bodies:
		var body: RigidBody3D = node as RigidBody3D
		if body != null and body.collision_layer != 0:
			var id: int = body.get_instance_id()
			loose[id] = _tracks[id] if _tracks.has(id) else Track.new()
			_follow(body, loose[id])
	_tracks = loose


func _follow(body: RigidBody3D, track: Track) -> void:
	track.quiet -= 1
	var now: Vector3 = body.linear_velocity
	if track.quiet > 0 or now.length() > JUMP_SPEED:
		track.velocities.clear()
		return
	var change: Vector3 = Vector3.ZERO
	for before: Vector3 in track.velocities:
		if (now - before).length() > change.length():
			change = now - before
	track.velocities.append(now)
	if track.velocities.size() > HIT_TICKS:
		track.velocities.remove_at(0)
	if change.length() <= _min_speed:
		return
	var touch: Dictionary = _touch(body)
	# A throw or a rope pulls that hard too, but nothing is there to push the crate that way.
	if not touch.is_empty() and change.normalized().dot(touch["normal"]) > PUSH_DOT:
		track.quiet = QUIET_TICKS
		hit.emit(touch["point"], change)


func _touch(body: RigidBody3D) -> Dictionary:
	var around: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	around.shape_rid = PhysicsServer3D.body_get_shape(body.get_rid(), 0)
	around.transform = body.global_transform \
			* PhysicsServer3D.body_get_shape_transform(body.get_rid(), 0)
	around.margin = TOUCH_M
	around.collision_mask = body.collision_mask
	around.exclude = [body.get_rid()]
	return body.get_world_3d().direct_space_state.get_rest_info(around)
