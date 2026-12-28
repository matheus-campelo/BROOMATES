class_name SnapshotBuffer
extends RefCounted
## Plays another computer's snapshots back a fixed delay behind the least delayed
## arrival, so the display lags the sender by the network delay plus DELAY_S, and
## goes on by velocity for a moment when they run out (CONTRACTS 7.1). When the
## route gets slower than the least delayed arrival it remembers, running out is
## the proof: the clock steps back and the display re-delays instead of
## extrapolating and snapping back on every packet until the memory fades.

const DELAY_S: float = 0.1
const MAX_EXTRAPOLATION_S: float = 0.25
const CLOCK_SLEW: float = 0.1
const CLOCK_FORGET_S_PER_S: float = 0.002
## How fast the clock steps back, per second of display, while starved.
const REBUFFER_SLEW: float = 0.4
## Fastest turn extrapolated while starved: the broom's yaw, not its wobble.
const MAX_SPIN_RAD_S: float = 2.5

var _snapshots: Array[BodySnapshot] = []
## The last snapshot played past, kept so a starved display can keep turning.
var _before: BodySnapshot = null
var _clock_target: float = 0.0
var _clock: float = 0.0


## Returns false for a snapshot older than the newest one, which is dropped.
func push(snapshot: BodySnapshot, arrival: float) -> bool:
	# The least delayed packet gives the best estimate of the sender's clock, so the
	# target only rises at once and forgets slowly in case the route changes.
	var sample_clock: float = snapshot.time - arrival
	if _snapshots.is_empty():
		_clock_target = sample_clock
		_clock = sample_clock
	_clock_target = maxf(_clock_target, sample_clock)
	if not _snapshots.is_empty() and snapshot.time <= _snapshots[-1].time:
		return false
	_snapshots.append(snapshot)
	return true


func is_empty() -> bool:
	return _snapshots.is_empty()


func sample(now: float, delta: float) -> BodySnapshot:
	_clock_target -= CLOCK_FORGET_S_PER_S * delta
	_clock = move_toward(_clock, _clock_target, CLOCK_SLEW * delta)
	var play_time: float = now + _clock - DELAY_S
	while _snapshots.size() > 1 and _snapshots[1].time <= play_time:
		_before = _snapshots[0]
		_snapshots.remove_at(0)
	var from: BodySnapshot = _snapshots[0]
	if _snapshots.size() == 1 and play_time > from.time:
		# Starved: every packet now arrives later than the remembered least
		# delayed one, so that memory is of another route. Step the clock back
		# toward the arrivals we get; they raise the target again on push.
		var pull: float = minf(play_time - from.time, REBUFFER_SLEW * delta)
		_clock -= pull
		_clock_target = minf(_clock_target, _clock)
		play_time -= pull
	var shown: BodySnapshot = BodySnapshot.new()
	shown.time = play_time
	shown.position = from.position
	shown.rotation = from.rotation
	shown.velocity = from.velocity
	shown.flags = from.flags
	shown.teleports = from.teleports
	shown.reason = from.reason
	if play_time <= from.time:
		return shown
	if _snapshots.size() == 1:
		var ahead: float = play_time - from.time
		shown.position += from.velocity * minf(ahead, MAX_EXTRAPOLATION_S)
		shown.rotation = _spun(from, minf(ahead, MAX_EXTRAPOLATION_S))
		if ahead > MAX_EXTRAPOLATION_S:
			shown.velocity = Vector3.ZERO
	elif _snapshots[1].teleports == from.teleports:
		var to: BodySnapshot = _snapshots[1]
		var weight: float = inverse_lerp(from.time, to.time, play_time)
		shown.position = from.position.lerp(to.position, weight)
		shown.rotation = from.rotation.slerp(to.rotation, weight)
		shown.velocity = from.velocity.lerp(to.velocity, weight)
	return shown


## Where the turn between the last two snapshots takes the body in `ahead`
## seconds, so a starved display keeps turning instead of stepping at the
## packet rate. A body the host put somewhere does not turn out of its past.
func _spun(from: BodySnapshot, ahead: float) -> Quaternion:
	if _before == null or _before.teleports != from.teleports \
			or from.time <= _before.time or ahead <= 0.0:
		return from.rotation
	# Past the end of a slerp, never Quaternion(axis, angle): a body that does not turn
	# has no axis, which a release build draws as NaN, and the same heading sent with the
	# other sign reads as a full circle.
	var angle: float = _before.rotation.angle_to(from.rotation)
	var turning_s: float = maxf(from.time - _before.time, angle / MAX_SPIN_RAD_S)
	return _before.rotation.slerp(from.rotation, 1.0 + ahead / turning_s).normalized()
