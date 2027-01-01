extends RoomCheck # seconds: 5 # green: ^SNAPSHOT BUFFER SUMMARY: [1-9][0-9]* passed, 0 failed
## What SnapshotBuffer shows between, past and without packets, on made-up arrivals.
## Intent: docs/CONTRACTS.md 7.1 (100 ms behind, at most 250 ms without news, a slower
## route re-delays, and a starved body goes on turning as in its last two packets).
## Run: godot --headless --path . --script res://tests/snapshot_buffer_check.gd

const PACKET_S: float = 1.0 / 30.0
const STARVED_S: float = 0.2
## A packet rounds the heading to half floats, and going on without news multiplies that:
## up to 0.47 degrees, measured.
const TURN_ERROR_DEG: float = 1.0


## Counts what the engine complains about: a debug build still shows the right turn then,
## and only a release build shows a broken one.
class EngineErrors extends Logger:
	var count: int = 0

	func _log_error(_function: String, _file: String, _line: int, _code: String,
			_rationale: String, _editor_notify: bool, _error_type: int,
			_script_backtraces: Array[ScriptBacktrace]) -> void:
		count += 1


func _run() -> void:
	_the_buffer_keeps_its_rules()
	_a_slower_route_rebuffers()
	_a_starved_body_goes_on_turning()
	_finish("SNAPSHOT BUFFER")


## CONTRACTS 7.1: late packets are dropped, the display runs 100 ms behind, goes
## on for at most 250 ms without news, and never glides to where the host put it.
func _the_buffer_keeps_its_rules() -> void:
	var buffer: SnapshotBuffer = SnapshotBuffer.new()
	for tenth: int in [0, 1, 3, 2]:
		var walked: BodySnapshot = BodySnapshot.new()
		walked.time = 5.0 + tenth * 0.1
		walked.position.x = tenth
		walked.velocity.x = 10.0
		_equal(buffer.push(walked, tenth * 0.1), tenth != 2, "packet %d is played or dropped" % tenth)
	var shown: Array = [0.25, 0.4, 0.5, 0.65, 2.0].map(func(now: float) -> float:
		return snappedf(buffer.sample(now, 0.0).position.x, 0.01))
	_equal(shown, [1.5, 3.0, 4.0, 5.5, 5.5], "100 ms behind, then at most 250 ms by velocity")
	var put: BodySnapshot = BodySnapshot.new()
	put.time = 7.2
	put.position.x = 50.0
	put.teleports = 1
	buffer.push(put, 2.2)
	_equal([buffer.sample(2.25, 0.0).position.x < 6.0, buffer.sample(2.31, 0.0).position.x], [true, 50.0],
			"it jumps to where the host put it")


## The route gets 350 ms slower mid-flight (a relay change, a busy Wi-Fi): the
## remembered least delayed packet is from the old route, so it must re-delay.
func _a_slower_route_rebuffers() -> void:
	var buffer: SnapshotBuffer = SnapshotBuffer.new()
	var pending: Array = []
	var before: Vector3 = Vector3.INF
	var before_yaw: float = 0.0
	var worst: float = 0.0
	var counts: Array[int] = [0, 0]  # frozen ticks, ticks with a stepped turn
	for tick: int in 720:
		var now: float = tick / 60.0
		if tick % 2 == 0:
			var a: float = 0.4 * now
			var snap: BodySnapshot = BodySnapshot.new()
			snap.time = now
			snap.position = Vector3(20.0 * sin(a), 5.0, 20.0 * (1.0 - cos(a)))
			snap.velocity = Vector3(8.0 * cos(a), 0.0, 8.0 * sin(a))
			snap.rotation = Quaternion(Vector3.UP, -a)
			pending.append([now + (0.04 if now < 3.0 else 0.39), snap])
		for p: Array in pending.filter(func(p: Array) -> bool: return p[0] <= now):
			buffer.push(p[1], p[0])
		pending = pending.filter(func(p: Array) -> bool: return p[0] > now)
		if buffer.is_empty(): continue
		var shown: BodySnapshot = buffer.sample(now, 1.0 / 60.0)
		if now >= 5.0 and before != Vector3.INF:
			worst = maxf(worst, (shown.position - before - shown.velocity / 60.0).length())
			counts[0] += int(shown.position.distance_to(before) < 0.001)
			counts[1] += int(absf(angle_difference(shown.rotation.get_euler().y, before_yaw)) < 0.000001)
		before = shown.position
		before_yaw = shown.rotation.get_euler().y
	_equal([worst < 0.02, counts], [true, [0, 0]], "a slower route re-delays (%.3f m)" % worst)


## At every heading, because rounding and the sign of the quaternion depend on it.
func _a_starved_body_goes_on_turning() -> void:
	var errors: EngineErrors = EngineErrors.new()
	OS.add_logger(errors)
	var shown_rates: Dictionary[float, float] = {
		0.0: 0.0, 1.0: 1.0, -1.0: -1.0, 6.0: SnapshotBuffer.MAX_SPIN_RAD_S}
	for rate: float in shown_rates:
		var worst: float = 0.0
		for tenth: int in 3600:
			var yaw: float = deg_to_rad(tenth * 0.1)
			var last: float = yaw + rate * PACKET_S
			var buffer: SnapshotBuffer = SnapshotBuffer.new()
			buffer.push(_sent(yaw, 0.0), 0.0)
			buffer.push(_sent(last, PACKET_S), PACKET_S)
			var shown: BodySnapshot = buffer.sample(PACKET_S + SnapshotBuffer.DELAY_S + STARVED_S, 0.0)
			worst = maxf(worst, absf(angle_difference(shown.rotation.get_euler().y,
					last + shown_rates[rate] * STARVED_S)))
		_equal(rad_to_deg(worst) < TURN_ERROR_DEG, true,
				"without news, a turn of %.0f rad/s goes on at %.1f from every heading (%.2f degrees off)"
				% [rate, shown_rates[rate], rad_to_deg(worst)])
	OS.remove_logger(errors)
	_equal(errors.count, 0, "and the engine complains about none of them")


## As BodyMirror sends the broom, after the trip through the packet.
func _sent(yaw: float, time: float) -> BodySnapshot:
	var snapshot: BodySnapshot = BodySnapshot.new()
	snapshot.time = time
	snapshot.rotation = Basis(Vector3.UP, yaw).get_rotation_quaternion()
	return BodySnapshot.from_bytes(snapshot.to_bytes())
