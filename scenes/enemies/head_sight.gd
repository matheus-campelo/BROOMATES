class_name HeadSight
extends RefCounted
## What a wizard sees with their own eyes (GDD 5.1, CONTRACTS 1): the way the head points and
## what stands in between, never what the camera shows. It is what freezes the mannequin.
## It names no script of an enemy: wizards use it, and through LootItem that would load the
## loot of the night before ItemData is ready.

const MANNEQUINS: StringName = &"mannequins"
const REACH_M: float = 35.0
const HALF_CONE_RAD: float = deg_to_rad(50.0)
## Of the wizard's height, so whoever crouches behind a shelf sees no further than it.
const EYES_SHARE: float = 0.74
const ENEMY_BIT: int = 1 << 5
const OPAQUE_BIT: int = 1 << 9
const MASK: int = WinchAim.WALL_LAYER_BIT | ENEMY_BIT | OPAQUE_BIT
## Between the head and one enemy: a display case has two.
const MOST_PANES: int = 4
## From the edges of its capsule, so that a counter hides less than all of it.
const INSET_M: float = 0.2


static func eyes_of(wizard: CharacterBody3D) -> Vector3:
	return wizard.global_transform * (Vector3.UP * _height_of(wizard) * EYES_SHARE)


## Along the ground, even while TumbleTilt still leans the drawn body back up. Aboard the broom
## it is the broom's own heading.
static func facing_of(wizard: CharacterBody3D) -> Vector3:
	var yaw: float = (wizard.get_node(^"VisualRoot") as Node3D).rotation.y
	return wizard.global_basis * Vector3.FORWARD.rotated(Vector3.UP, yaw)


## One look at its feet, its middle or its head is enough.
static func sees(wizard: CharacterBody3D, enemy: CharacterBody3D) -> bool:
	if wizard.call(&"is_tumbled") or wizard.is_in_group(RemoteWizard.ASLEEP):
		return false
	var eyes: Vector3 = eyes_of(wizard)
	var height_m: float = _height_of(enemy)
	var middle: Vector3 = enemy.global_position + Vector3.UP * height_m * 0.5
	if eyes.distance_to(middle) > REACH_M or not is_ahead(facing_of(wizard), middle - eyes):
		return false
	for up_m: float in [height_m * 0.5, height_m - INSET_M, INSET_M]:
		if _is_open(eyes, enemy.global_position + Vector3.UP * up_m, enemy):
			return true
	return false


static func _height_of(body: CharacterBody3D) -> float:
	return ((body.get_node(^"CollisionShape3D") as CollisionShape3D).shape as CapsuleShape3D).height


static func is_ahead(facing: Vector3, way: Vector3) -> bool:
	return facing.angle_to(way) <= HALF_CONE_RAD


## Glass and clear ice are world_static without vision_occluder, and are looked through.
static func _is_open(eyes: Vector3, point: Vector3, enemy: CharacterBody3D) -> bool:
	var look: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(eyes, point, MASK)
	var panes: Array[RID] = []
	for pane: int in MOST_PANES + 1:
		look.exclude = panes
		var hit: Dictionary = enemy.get_world_3d().direct_space_state.intersect_ray(look)
		if hit.is_empty() or hit["collider"] == enemy:
			return true
		if (hit["collider"] as CollisionObject3D).collision_layer & (ENEMY_BIT | OPAQUE_BIT):
			return false
		panes.append(hit["rid"])
	return false
