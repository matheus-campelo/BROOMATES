class_name WeightPad
extends Area3D
## Knows what stands on it and whether that is heavy, for everything that answers to
## weight: the spring mine (GDD 5.2), the plates of the timed door and the launch seesaw
## (GDD 4.4).
##
## Tree: WeightPad (Area3D, sees the layers 2 to 6 or fewer) > CollisionShape3D

## A wizard has no mass of its own, and weighs this with or without full hands. An enemy too.
const WIZARD_KG: float = 60.0
## Any wizard and any piece that takes two hands. Lighter ones have to be stacked.
const HEAVY_KG: float = 30.0
## Loose things fall at 9.8 m/s2 and wizards at 18: this gives both the same arc.
const LOOSE_SHARE: float = 0.74


## Whatever is held or moored stays out of it.
func on_top() -> Array[Node3D]:
	return get_overlapping_bodies().filter(func(body: Node3D) -> bool:
		return not (body is RigidBody3D and (body as RigidBody3D).freeze))


func is_heavy() -> bool:
	var kg: float = 0.0
	for body: Node3D in on_top():
		if body is CharacterBody3D:
			kg += WIZARD_KG
		elif body is RigidBody3D:
			kg += (body as RigidBody3D).mass * BroomCargo.CARGO_KG_PER_MASS
	return kg >= HEAVY_KG


## toss is what a wizard takes off with. The host throws, except the hats, which each
## computer throws its own.
static func fling(body: Node3D, toss: Vector3) -> void:
	var is_host: bool = body.multiplayer.is_server()
	if body is RigidBody3D and (body is DetachedProp or is_host):
		(body as RigidBody3D).linear_velocity = toss * LOOSE_SHARE
	elif body is CharacterBody3D and is_host:
		SpellEffect.knock_over(body as CharacterBody3D, toss)
