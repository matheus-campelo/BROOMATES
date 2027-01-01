class_name FragileHits
extends RefCounted
## Tells when a loose crate hits something hard. It reads how each one moves and what it
## touches, so it works the same for a guest, whose copies never collide (CONTRACTS 7.5).

## Where they touched, and the velocity that the crate won or lost there.
signal hit(at: Vector3, change: Vector3)

## A hit takes this long: a corner touches before the rest does, and a guest hears of the
## crate only every second tick.
const HIT_TICKS: int = 3
## A crate that hits with a corner first falls flat right after: that is one hit.
const QUIET_TICKS: int = 8
## The line between the last snapshot before a hit and the first one after it can turn
## back this far from what was hit.
const TOUCH_M: float = 0.3
## How much of the change has to point away from what was hit; the rest is friction.
const PUSH_DOT: float = 0.6

var _min_speed: float
## By instance id of the body.
var _tracks: Dictionary[int, Track] = {}


class Track:
	var velocities: PackedVector3Array = []
	var quiet: int = 0


func _init(min_speed: float) -> void:
	_min_speed = min_speed


## Once per physics tick, with every body that nobody holds here. One that a guest still
## shows as carried is left out: the hands move it, nothing hits it. One in the basket is still
## among them, without collision.
func poll(bodies: Array[Node]) -> void:
	var loose: Dictionary[int, Track] = {}
	for node: Node in bodies:
		var body: RigidBody3D = node as RigidBody3D
		var crate: SharedCrate = node as SharedCrate
		if body != null and body.collision_layer != 0 \
				and (crate == null or not crate.is_carried_there):
			var id: int = body.get_instance_id()
			loose[id] = _tracks[id] if _tracks.has(id) else Track.new()
			_follow(body, loose[id])
	_tracks = loose


func _follow(body: RigidBody3D, track: Track) -> void:
	track.quiet -= 1
	var now: Vector3 = body.linear_velocity
	if track.quiet > 0:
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
	var touch: KinematicCollision3D = body.move_and_collide(Vector3.ZERO, true, TOUCH_M, true)
	# A throw or a rope pulls that hard too, but nothing is there to push the crate that way.
	if touch != null and change.normalized().dot(touch.get_normal()) > PUSH_DOT:
		track.quiet = QUIET_TICKS
		hit.emit(touch.get_position(), change)
