class_name HeldCrateTests
extends RefCounted
## A crate in a player's hands, and the wizard who holds it, beside the broom and a counter.
## Intent: two bugs. To the physics both are bodies that nothing moves, so a crate held
## against the broom kept a friend on the ground, and so did a wizard who stood on the hull.
## And what is lower than the chest pulled the crate into the body of its holder, as a wall.
## The seats and seat signs had no shape, so the crate passed through them, and a quick turn
## swung a corner of it into low furniture. Nor had the winch, horn and shield of the broom, and
## the signs of the arena had one only on their post, so it passed through those too.

const FAR: Vector3 = Vector3(6.0, 0.0, 0.0)
const AS_ON_AN_EMPTY_PAD_M: float = 0.15
const THROWN_M: float = 0.2
## For this long a broom that takes off does not anchor again.
const GRACE_TICKS: int = int(BroomLanding.TAKEOFF_GRACE_TIME * 60.0)
const CLIMB_TICKS: int = 90
const WALK_TICKS: int = 90
## The middle of the front of the ledge in the arena, which is 0.95 m high.
const LEDGE: Vector3 = Vector3(-6.0, 0.95, 3.5)
const BODY_RADIUS: float = 0.35
const CRATE_HALF: float = 0.525
const LOOKS_DOWN: float = -0.6

var _tree: SceneTree = null
var _holder: WizardPlayer = null
var _pilot: WizardPlayer = null
var _crate: RigidBody3D = null
var _broom: Broom = null
var _pad: Transform3D = Transform3D.IDENTITY
## How far the last take-off pushed the crate or its holder.
var _thrown_m: float = 0.0


func run_take_off(tree: SceneTree, world: Node3D, assert_equal: Callable) -> void:
	_tree = tree
	_holder = world.get_node(^"WizardPlayer") as WizardPlayer
	_pilot = world.get_node(^"WizardPlayerP2") as WizardPlayer
	_crate = world.get_node(^"TestHeavyCrate") as RigidBody3D
	_broom = world.get_node(^"Broom") as Broom
	await _land()
	_pad = _broom.global_transform
	var free: Vector3 = await _take_off(FAR, true, CLIMB_TICKS)
	assert_equal.call(free.y > 2.0, true, "The broom takes off: %.2f m" % free.y)
	for spot: Vector3 in [Vector3(1.2, 0.0, 0.0), Vector3(0.0, 0.0, -2.5)]:
		var climb: Vector3 = await _take_off(spot, true, CLIMB_TICKS)
		assert_equal.call(climb.distance_to(free) < AS_ON_AN_EMPTY_PAD_M and _thrown_m < THROWN_M,
			true, "A crate held at %s neither holds it back (%.2f m) nor is thrown (%.2f m)"
			% [spot, climb.y, _thrown_m])
	free = await _take_off(FAR, false, GRACE_TICKS)
	var ridden: Vector3 = await _take_off(Vector3(0.0, 0.9, 1.2), false, GRACE_TICKS)
	assert_equal.call(ridden.distance_to(free) < AS_ON_AN_EMPTY_PAD_M, true,
		"Nor does a wizard on the hull: %.2f m, %.2f m alone" % [ridden.y, free.y])
	await _walk_to_seats(assert_equal)
	await _walk_to_nose(assert_equal)


## The holder walks up to the ledge with their own keys, looking ahead and looking down.
func run_counter(tree: SceneTree, world: Node3D, assert_equal: Callable) -> void:
	_tree = tree
	_holder = world.get_node(^"WizardPlayer") as WizardPlayer
	_crate = world.get_node(^"TestHeavyCrate") as RigidBody3D
	var hands: PlayerHands = _holder.get_node(^"HandsController") as PlayerHands
	var camera: ThirdPersonCamera = _holder.get_node(^"CameraRig") as ThirdPersonCamera
	for pitch: float in [0.0, LOOKS_DOWN]:
		_holder.global_position = Vector3(LEDGE.x, 0.05, LEDGE.z + 3.0)
		_holder.velocity = Vector3.ZERO
		(_holder.get_node(^"VisualRoot") as Node3D).global_rotation.y = 0.0
		camera.apply_look_delta(-camera.get_yaw(), pitch - camera.get_pitch())
		_crate.global_position = _holder.global_position + Vector3(0.0, 1.0, -1.25)
		hands.grab_body(_crate)
		await _ticks(40)
		Input.action_press(&"move_forward")
		var nearest: float = INF
		for tick: int in WALK_TICKS:
			await _tree.physics_frame
			var ahead: Vector3 = _crate.global_position - _holder.global_position
			nearest = minf(nearest, Vector2(ahead.x, ahead.z).length())
		Input.action_release(&"move_forward")
		assert_equal.call(nearest >= BODY_RADIUS + CRATE_HALF, true,
			"Walked to a ledge, the crate stays out of the body: %.2f m from its middle" % nearest)
		var under: Vector3 = _crate.global_position - Vector3(0.0, CRATE_HALF, 0.0)
		assert_equal.call(under.z < LEDGE.z and under.y >= LEDGE.y, true,
			"And is held over it: %.2f m high, %.2f m in" % [under.y, LEDGE.z - under.z])
		hands.force_drop()
		await _ticks(2)
	await _turn_to_ledge(world, assert_equal)
	await _walk_through_signs(world, assert_equal)


## The holder walks up to each seat from the side of its sign, by the anchored broom.
func _walk_to_seats(assert_equal: Callable) -> void:
	for index: int in _broom.get_seat_count():
		var seat: Marker3D = _broom.get_seat_marker(index)
		await _walk_at(seat.get_node(^"CarryBlock/Sign") as Node3D, Vector3.RIGHT,
				CarryCollision.CARRY_BLOCK_MASK, assert_equal)


## And up to each part on the nose from both of its sides, the shield raised.
func _walk_to_nose(assert_equal: Callable) -> void:
	for part: String in ["Winch", "Horn", "Shield"]:
		for side: Vector3 in [Vector3.LEFT, Vector3.RIGHT]:
			if part == "Shield":
				_broom.get_shield().show_state(false, 1.0)
				_broom.get_shield().raise()
			await _walk_at(_broom.get_node("NoseCarryBlock/" + part) as Node3D, side,
					CarryCollision.CARRY_BLOCK_MASK, assert_equal)


## And through the board of each arena sign, beside its post.
func _walk_through_signs(world: Node3D, assert_equal: Callable) -> void:
	for path: String in ["SignTakeoff", "SignRings", "SignAbyss", "SignTumble"]:
		var board: Node3D = world.get_node("GreyboxArena/%s/Board" % path) as Node3D
		var beside: Node3D = board.get_node(^"CarryBlock/Shape") as Node3D
		await _walk_at(beside, board.global_basis.z, CarryCollision.CARRY_UNDER_MASK, assert_equal,
				board.global_basis.x)


func _walk_at(part: Node3D, from: Vector3, mask: int, assert_equal: Callable,
		aside: Vector3 = Vector3.ZERO) -> void:
	var at: Vector3 = (part.global_position + aside) * Vector3(1.0, 0.0, 1.0)
	await _hold_at(at + from * 2.2 + Vector3.UP * 0.05, atan2(from.x, from.z))
	Input.action_press(&"move_forward")
	var walk: Vector2 = await _watch(WALK_TICKS, mask)
	Input.action_release(&"move_forward")
	assert_equal.call(int(walk.x), 0, "Walked to %s, the crate is never in it: %d ticks"
			% [part.get_parent().get_parent().name + "/" + part.name, walk.x])
	assert_equal.call(walk.y >= BODY_RADIUS + CRATE_HALF, true,
			"And stays out of the body: %.2f m from its middle" % walk.y)
	CarryHands.of(_holder).force_drop()
	await _ticks(2)


## The holder stands by the ledge with their back or side to it, and turns to it at once.
func _turn_to_ledge(world: Node3D, assert_equal: Callable) -> void:
	# The post of the sign beside the ledge is tall, so it stops the crate as a wall does.
	(world.get_node(^"GreyboxArena/SignRings") as CollisionObject3D).collision_layer = 0
	var inside: int = 0
	for away: float in [0.9, 1.2, 1.5, 1.8]:
		for yaw: float in [PI, PI * 0.5, -PI * 0.5]:
			await _hold_at(Vector3(LEDGE.x, 0.05, LEDGE.z + away), yaw)
			Input.action_press(&"move_forward")
			inside += int((await _watch(8, 1)).x)
			Input.action_release(&"move_forward")
			inside += int((await _watch(20, 1)).x)
			CarryHands.of(_holder).force_drop()
			await _ticks(2)
	assert_equal.call(inside, 0,
		"Turned quickly to a ledge, no corner of the crate cuts into it: %d ticks" % inside)


## The holder at a spot, facing that way with the camera ahead, with the crate in their hands.
func _hold_at(at: Vector3, yaw: float) -> void:
	var camera: ThirdPersonCamera = _holder.get_node(^"CameraRig") as ThirdPersonCamera
	# The camera looks where the walk goes: ahead of the wizard only when the walk is over.
	var look: float = 0.0 if is_equal_approx(at.x, LEDGE.x) else yaw
	camera.apply_look_delta(look - camera.get_yaw(), -camera.get_pitch())
	_holder.global_position = at
	_holder.velocity = Vector3.ZERO
	(_holder.get_node(^"VisualRoot") as Node3D).global_rotation.y = yaw
	_crate.global_position = at + Vector3(0.0, 2.5, 0.0)
	CarryHands.of(_holder).grab_body(_crate)
	await _ticks(40)


## x: ticks in which the crate was in something of those layers. y: how near it came to the
## middle of its holder.
func _watch(ticks: int, mask: int) -> Vector2:
	var shape_node: CollisionShape3D = _crate.get_node(^"CollisionShape3D") as CollisionShape3D
	var smaller: BoxShape3D = BoxShape3D.new()
	smaller.size = (shape_node.shape as BoxShape3D).size - Vector3.ONE * 0.02  # not a touch
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = smaller
	query.collision_mask = mask
	var seen: Vector2 = Vector2(0.0, INF)
	for tick: int in ticks:
		await _tree.physics_frame
		query.transform = shape_node.global_transform
		if not _crate.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
			seen.x += 1.0
		var ahead: Vector3 = _crate.global_position - _holder.global_position
		seen.y = minf(seen.y, Vector2(ahead.x, ahead.z).length())
	return seen


## The pilot boards and climbs with their own keys. How far the broom went in that time.
func _take_off(spot: Vector3, with_crate: bool, ticks: int) -> Vector3:
	var hands: PlayerHands = _holder.get_node(^"HandsController") as PlayerHands
	var middle: Vector3 = Vector3(_pad.origin.x, 0.05, _pad.origin.z)
	_holder.global_position = middle + spot
	_holder.velocity = Vector3.ZERO
	(_holder.get_node(^"VisualRoot") as Node3D).global_rotation.y = atan2(spot.x, spot.z)
	if with_crate:
		_crate.global_position = _holder.global_position + Vector3(0.0, 2.2, 0.0)
		hands.grab_body(_crate)
	_pilot.global_position = middle + Vector3(-1.6, 0.0, 0.6)
	_pilot.velocity = Vector3.ZERO
	await _ticks(40)
	Input.action_press(&"p2_interact")
	await _ticks(3)
	Input.action_release(&"p2_interact")
	await _ticks(40)
	var from: Vector3 = _broom.global_position
	var holder_from: Vector3 = _holder.global_position
	Input.action_press(&"p2_alt_up")
	await _ticks(ticks)
	Input.action_release(&"p2_alt_up")
	var climb: Vector3 = _broom.global_position - from
	# Over the seats of the anchored broom it was higher: it is back in the hands.
	_thrown_m = maxf(_crate.global_position.distance_to(hands.get_hold_target_position()),
		_holder.global_position.distance_to(holder_from))
	hands.force_drop()
	_holder.global_position = middle + FAR
	_crate.global_position = middle + FAR * 2.0
	_broom.release_seat(_pilot)
	await _ticks(2)
	_broom.global_transform = _pad
	_broom.linear_velocity = Vector3.ZERO
	_broom.angular_velocity = Vector3.ZERO
	await _land()
	return climb


func _land() -> void:
	for tick: int in 600:
		if _broom.is_anchored():
			return
		await _tree.physics_frame


func _ticks(count: int) -> void:
	for tick: int in count:
		await _tree.physics_frame
