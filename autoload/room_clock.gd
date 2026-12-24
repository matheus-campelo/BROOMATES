class_name RoomClock
extends RefCounted
## Seconds, one even step per physics tick: a slow frame runs several ticks in a
## row, and stamps from the real clock would bunch up with them. Never ahead of
## the real clock, because SnapshotBuffer trusts the most advanced stamp it saw.

## Two ticks: how far it lags inside a frame that runs three of them.
const LAG_SEC: float = 2.0 / 60.0
const SLEW: float = 0.1
const SNAP_SEC: float = 0.25

var now: float = 0.0


func tick(delta: float) -> void:
	var behind: float = real() - now - delta
	now += delta
	if behind > SNAP_SEC:
		now += behind
	elif behind > LAG_SEC:  # a stall dropped ticks
		now += delta * SLEW
	now = minf(now, real())


static func real() -> float:
	return Time.get_ticks_usec() / 1000000.0
