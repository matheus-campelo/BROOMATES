class_name CameraBoom
extends RefCounted
## Where the third-person camera sits on its boom, so a wall never pushes it
## into the wizard: instead of ending at the shoulder (inside the hat), the
## path from the full-length spot ends above the hat, and a blocked camera
## slides along it, up and over.

## Metres above the shoulder pivot (1.35 m); the hat tip is at 2.02 m.
const OVER_HAT_M: float = 1.0


## Camera position in the arm's own space. On foot whatever stops the arm or the
## raised path stops the camera, which keeps the wizard in sight, and a ceiling
## limits the rise. Seated wizards pass through the arch, where an arm that
## starts at the shoulder collapses although the way above the hats is clear, so
## in flight the farther of the two wins.
static func camera_spot(arm: SpringArm3D, flying: bool) -> Vector3:
	var rise: Vector3 = Vector3.UP * OVER_HAT_M
	var full: Vector3 = arm.transform * Vector3(0.0, 0.0, arm.spring_length)
	var reach: float = 1.0
	if arm.shape != null:
		# Not get_hit_length(): it stays 0 until the arm's first physics tick, and
		# the first pictures of an arena are drawn before that.
		reach = _sweep(arm, arm.position, full)
		if not flying:
			rise *= _sweep(arm, arm.position, arm.position + rise)
		var raised_reach: float = _sweep(arm, arm.position + rise, full)
		reach = maxf(reach, raised_reach) if flying else minf(reach, raised_reach)
	return arm.transform.affine_inverse() * (arm.position + rise).lerp(full, reach)


static func _sweep(arm: SpringArm3D, from: Vector3, to: Vector3) -> float:
	var rig: Transform3D = arm.get_parent_node_3d().global_transform
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = arm.shape
	query.collision_mask = arm.collision_mask
	query.transform.origin = rig * from
	query.motion = rig.basis * (to - from)
	return arm.get_world_3d().direct_space_state.cast_motion(query)[0]
