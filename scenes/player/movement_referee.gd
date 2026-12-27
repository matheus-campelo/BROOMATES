class_name MovementReferee
extends RefCounted
## The host's judgement of where one guest says its own wizard is. A guest moves
## its wizard before asking, so the only answers are yes and "go back".

## Metres per second a wizard can really cover: a sprint is 8.2, a sprinting jump
## 10.3. Falling is not counted, gravity has no limit.
const REACH_PER_SEC: float = 12.0
## What a wizard may cover at once after a moment without news from its computer.
const MAX_REACH: float = 12.0
const WORLD_STATIC_BIT: int = 1

## Last place the host agreed with.
var accepted: BodySnapshot = BodySnapshot.new()

var _reach: float = MAX_REACH
var _judged_at: float
var _body: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()


func _init(spawn: Vector3, now: float) -> void:
	accepted.position = spawn
	_judged_at = now
	# A crouching wizard 10 cm thinner than the real one: touching a wall is fine.
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = 0.25
	capsule.height = 0.85
	_body.shape = capsule
	_body.collision_mask = WORLD_STATIC_BIT


## False when no wizard could be there; the last accepted place stays.
func accepts(claim: BodySnapshot, now: float, space: PhysicsDirectSpaceState3D) -> bool:
	_reach = minf(_reach + REACH_PER_SEC * (now - _judged_at), MAX_REACH)
	_judged_at = now
	var step: Vector3 = claim.position - accepted.position
	step.y = maxf(step.y, 0.0)
	_body.transform.origin = claim.position + Vector3.UP * WizardPosture.CROUCH_HEIGHT * 0.5
	if step.length() > _reach or not space.intersect_shape(_body, 1).is_empty():
		return false
	_reach -= step.length()
	accepted = claim
	return true


## Aboard the broom the host knows the place, and the claim only brings the rest.
func carry(claim: BodySnapshot, place: Vector3, now: float) -> void:
	claim.position = place
	accepted = claim
	_judged_at = now


## The host itself puts the wizard somewhere: whatever its computer sent before
## hearing about it no longer counts. The reach stays as it is, or a refused claim
## would pay for the next jump.
func put(position: Vector3, reason: GreyboxArena.Move) -> void:
	var placed: BodySnapshot = BodySnapshot.new()
	placed.time = accepted.time
	placed.position = position
	placed.flags = accepted.flags
	placed.teleports = (accepted.teleports + 1) % 256
	placed.reason = reason
	accepted = placed


## Late, repeated, or sent before the last put.
func is_stale(claim: BodySnapshot) -> bool:
	return claim.teleports != accepted.teleports or claim.time <= accepted.time
