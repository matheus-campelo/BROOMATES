class_name BodyJump
extends RefCounted
## Puts a wizard or an enemy somewhere else at once (CONTRACTS 7.9).


## Jolt takes a CharacterBody3D that is put elsewhere for one that rushes there within the
## tick, at thousands of m/s, and the loot it touches flies off the island. A static body it
## just puts there, and force_update_transform tells it while the body still is one.
static func to(body: CharacterBody3D, place: Vector3) -> void:
	var rid: RID = body.get_rid()
	var mode: PhysicsServer3D.BodyMode = PhysicsServer3D.body_get_mode(rid)
	PhysicsServer3D.body_set_mode(rid, PhysicsServer3D.BODY_MODE_STATIC)
	body.global_position = place
	body.force_update_transform()
	PhysicsServer3D.body_set_mode(rid, mode)
	body.velocity = Vector3.ZERO
	body.reset_physics_interpolation()
