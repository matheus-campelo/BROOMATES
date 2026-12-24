extends RefCounted
## Manual interpolation candidate: plays host snapshots back a fixed delay
## behind the least delayed arrival, so the display lags the host by the network
## delay plus DELAY_S, and extrapolates by velocity when they run out.

const DELAY_S: float = 0.1
const MAX_EXTRAPOLATION_S: float = 0.25
const CLOCK_SLEW: float = 0.1
const CLOCK_FORGET_S_PER_S: float = 0.002


class Snapshot:
	var time: float
	var position: Vector3
	var rotation: Quaternion
	var velocity: Vector3


var _snapshots: Array[Snapshot] = []
var _clock_target: float = 0.0
var _clock: float = 0.0


## Returns false for a snapshot older than the newest one, which is dropped.
func push(snapshot: Snapshot, arrival: float) -> bool:
	# The least delayed packet gives the best host clock estimate, so the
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


func sample(now: float, delta: float) -> Transform3D:
	_clock_target -= CLOCK_FORGET_S_PER_S * delta
	_clock = move_toward(_clock, _clock_target, CLOCK_SLEW * delta)
	var play_time: float = now + _clock - DELAY_S
	while _snapshots.size() > 2 and _snapshots[1].time <= play_time:
		_snapshots.remove_at(0)
	var from: Snapshot = _snapshots[0]
	if _snapshots.size() > 1 and play_time < _snapshots[1].time:
		var to: Snapshot = _snapshots[1]
		var weight: float = clampf(inverse_lerp(from.time, to.time, play_time), 0.0, 1.0)
		return Transform3D(Basis(from.rotation.slerp(to.rotation, weight)),
				from.position.lerp(to.position, weight))
	var last: Snapshot = _snapshots[-1]
	var ahead: float = clampf(play_time - last.time, 0.0, MAX_EXTRAPOLATION_S)
	return Transform3D(Basis(last.rotation), last.position + last.velocity * ahead)
