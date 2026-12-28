class_name SwapSpell
extends SpellEffect
## Troca de Lugar: the caster and one wizard, enemy or crate end up where the other one was. A
## friend aboard the broom loses the seat to the caster, and a grimoire that was adrift
## is rescued by whoever takes its place over the void.

const BEADS: PackedScene = preload("res://scenes/vfx/spell_swap_beads.tscn")
const REACH_M: float = 14.0
const CONE_COS: float = 0.94
## Clear of the floor that the caster stood on.
const CRATE_RISE: Vector3 = Vector3(0.0, 0.6, 0.0)
const CRATE_HALF_M: float = 0.5
const WIZARD_RADIUS_M: float = 0.25

@onready var _broom: Broom = $"../../Broom"
@onready var _books: GrimoireSync = $"../../GrimoireSync"


func find(caster: CharacterBody3D, aim: Vector3) -> Array[PhysicsBody3D]:
	for body: PhysicsBody3D in _in_aim(caster, aim, REACH_M, CONE_COS):
		if _can_trade(caster, body):
			return [body]
	return []


func act(caster: CharacterBody3D, _aim: Vector3, targets: Array[PhysicsBody3D]) -> Vector3:
	var from: Vector3 = caster.global_position
	var to: Vector3 = _place_of(targets[0])
	if targets[0] is RigidBody3D:
		if targets[0] is Grimoire:
			_books.rescue()
		_arena.place(caster, to, BodySnapshot.Move.SWAPPED)
		_arena.place(targets[0] as RigidBody3D, from + CRATE_RISE, BodySnapshot.Move.SWAPPED)
		return to
	if targets[0] is BaseEnemy:
		_arena.place(caster, to, BodySnapshot.Move.SWAPPED)
		(targets[0] as BaseEnemy).put(from)
		return to
	var friend: CharacterBody3D = targets[0] as CharacterBody3D
	var seat: int = _broom.get_crew().seat_of(friend)
	if seat < 0:
		_arena.place(caster, to, BodySnapshot.Move.SWAPPED)
		_arena.place(friend, from, BodySnapshot.Move.SWAPPED)
		return to
	CarryHands.of(caster).force_drop()
	# Out of the seat first, or its own computer would leave the friend beside the broom.
	_broom.release_seat(friend)
	_arena.place(friend, from, BodySnapshot.Move.SWAPPED)
	_arena.place(caster, to, BodySnapshot.Move.SWAPPED)
	_broom.claim_seat(caster, seat)
	return to


func show_cast(from: Vector3, to: Vector3, _who: CharacterBody3D) -> void:
	_audio.play_at(&"spell_swap", from + Vector3.UP)
	_audio.play_at(&"spell_swap", to + Vector3.UP)
	(_vfx.spawn(BEADS, from + Vector3.UP) as SpellSwapBeads).cross_to(to + Vector3.UP)


## Whoever sleeps in a seat has no computer that could follow.
func _can_trade(caster: CharacterBody3D, body: PhysicsBody3D) -> bool:
	if body is RigidBody3D:
		return _has_room(caster, _place_of(body))
	if body is BaseEnemy:
		return (_has_room(body as BaseEnemy, caster.global_position)
				and _has_room(caster, body.global_position))
	var friend: CharacterBody3D = body as CharacterBody3D
	if friend.is_in_group(RemoteWizard.ASLEEP) or not _has_room(friend, caster.global_position):
		return false
	return SeatController.of(friend).is_seated() or (is_on_its_own(friend)
			and _has_room(caster, friend.global_position))


## Where a wizard's feet go to stand in for it.
func _place_of(body: PhysicsBody3D) -> Vector3:
	if body is CharacterBody3D:
		return body.global_position
	var down: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			body.global_position, body.global_position + Vector3.DOWN * CRATE_HALF_M,
			WinchAim.WALL_LAYER_BIT)
	return body.get_world_3d().direct_space_state.intersect_ray(down).get("position", down.to)


func _has_room(who: CharacterBody3D, feet: Vector3) -> bool:
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = WIZARD_RADIUS_M
	capsule.height = _height_of(who)
	var room: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	room.shape = capsule
	# Off the floor by as much as the feet may sink into it.
	room.transform.origin = feet + Vector3.UP * (capsule.height * 0.5 + 0.1)
	room.collision_mask = WinchAim.WALL_LAYER_BIT
	return who.get_world_3d().direct_space_state.intersect_shape(room, 1).is_empty()


func _height_of(who: CharacterBody3D) -> float:
	if who is BaseEnemy:
		return (who as BaseEnemy).height()
	return WizardPosture.CROUCH_HEIGHT if bool(who.call(&"is_crouching")) \
			else WizardPosture.STAND_HEIGHT
