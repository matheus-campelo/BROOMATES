class_name WindPush
extends RefCounted
## What any wind on the ground does to one body: the industrial fan and the gusts at the edge
## of the island. Each computer pushes its own wizards and every hat it shows, and the host
## the rest (CONTRACTS 7.13).


## One physics tick of push, in m/s2, on whatever no wall shelters from there.
static func blow(body: Node3D, push: Vector3, from: Vector3) -> void:
	if not WinchAim.is_free(body.get_world_3d(), from, AimRing.middle_of(body),
			body as PhysicsBody3D, WinchAim.WALL_LAYER_BIT):
		return
	var wizard: WizardPlayer = body as WizardPlayer
	var enemy: BaseEnemy = body as BaseEnemy
	var loose: RigidBody3D = body as RigidBody3D
	if wizard != null:
		wizard.air.push += push
	elif enemy != null:
		enemy.push += push
	elif loose != null and not loose.freeze and (body is DetachedProp or body.multiplayer.is_server()):
		loose.apply_central_force(push * loose.mass)
