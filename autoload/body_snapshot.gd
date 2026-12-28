class_name BodySnapshot
extends RefCounted
## Where a moving body was at one moment, and the 34 bytes that carry it between
## computers. What each flag means belongs to whoever sends the body.

const BYTES: int = 34
## Why a body is somewhere else at once. It lives here, in a class that names no scene
## script: naming the arena from here broke the typed arrays of NightPool at load.
## The number travels between computers: new reasons go at the end.
enum Move { FELL, SWAPPED, LAID_OUT, RESCUED, CORRECTED }

## Seconds on the sender's own clock, exact to 1 ms.
var time: float = 0.0
var position: Vector3 = Vector3.ZERO
var rotation: Quaternion = Quaternion.IDENTITY
var velocity: Vector3 = Vector3.ZERO
var flags: int = 0
## Goes up each time the body is put somewhere instead of moving there.
var teleports: int = 0
## Why it was put there the last of those times.
var reason: Move = Move.LAID_OUT


static func of(body: Node3D, speed: Vector3, at_time: float, body_flags: int,
		times_put: int) -> BodySnapshot:
	var snapshot: BodySnapshot = BodySnapshot.new()
	snapshot.time = at_time
	snapshot.position = body.global_position
	snapshot.rotation = body.global_basis.get_rotation_quaternion()
	snapshot.velocity = speed
	snapshot.flags = body_flags
	snapshot.teleports = times_put
	return snapshot


func has_flag(flag: int) -> bool:
	return flags & flag != 0


func to_bytes() -> PackedByteArray:
	var bytes: PackedByteArray = []
	bytes.resize(BYTES)
	bytes.encode_u32(0, roundi(time * 1000.0))
	for axis: int in 3:
		bytes.encode_float(4 + axis * 4, position[axis])
		bytes.encode_half(24 + axis * 2, velocity[axis])
	var turn: Vector4 = Vector4(rotation.x, rotation.y, rotation.z, rotation.w)
	for part: int in 4:
		bytes.encode_half(16 + part * 2, turn[part])
	bytes.encode_u16(30, flags)
	bytes.encode_u8(32, teleports)
	bytes.encode_u8(33, reason)
	return bytes


## Null when the bytes, which another computer wrote, are not a body.
static func from_bytes(bytes: PackedByteArray) -> BodySnapshot:
	if bytes.size() != BYTES or bytes.decode_u8(33) >= Move.size():
		return null
	var snapshot: BodySnapshot = BodySnapshot.new()
	snapshot.time = bytes.decode_u32(0) / 1000.0
	for axis: int in 3:
		snapshot.position[axis] = bytes.decode_float(4 + axis * 4)
		snapshot.velocity[axis] = bytes.decode_half(24 + axis * 2)
	var turn: Vector4 = Vector4.ZERO
	for part: int in 4:
		turn[part] = bytes.decode_half(16 + part * 2)
	snapshot.flags = bytes.decode_u16(30)
	snapshot.teleports = bytes.decode_u8(32)
	snapshot.reason = bytes.decode_u8(33) as Move
	if not (snapshot.position.is_finite() and snapshot.velocity.is_finite()
			and turn.length() > 0.9 and turn.length() < 1.1):
		return null
	turn = turn.normalized()
	snapshot.rotation = Quaternion(turn.x, turn.y, turn.z, turn.w)
	return snapshot
