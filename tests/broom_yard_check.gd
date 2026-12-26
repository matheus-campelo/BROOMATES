@abstract
class_name BroomYardCheck
extends RoomCheck
## Base of the checks that try the broom's rules in one game: brooms far from each
## other in an empty world, with whatever each check puts in their way.

const BROOM: PackedScene = preload("res://scenes/vehicles/broom.tscn")

var _next_place: Vector3 = Vector3(0.0, 20.0, 0.0)


## Far from the others: they are all in the same world.
func _new_broom(data: BroomData = null) -> Broom:
	var broom: Broom = BROOM.instantiate() as Broom
	if data != null:
		broom.data = data
	broom.position = _next_place
	_next_place.x += 40.0
	root.add_child(broom)
	return broom


func _fill(broom: Broom, group: int) -> Array[Node]:
	broom.set_group_size(group)
	var crew: Array[Node] = []
	for seat: int in group:
		crew.append(Node.new())
		root.add_child(crew[seat])
		broom.claim_seat(crew[seat])
	return crew


func _add_wall(place: Vector3) -> void:
	_add_block(place, Vector3(1.0, 12.0, 12.0) if place.z == 0.0 else Vector3(12.0, 12.0, 1.0))


func _add_block(place: Vector3, size: Vector3) -> StaticBody3D:
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = size
	var block: StaticBody3D = StaticBody3D.new()
	block.position = place
	block.add_child(shape)
	root.add_child(block)
	return block


func _pace(broom: Broom) -> float:
	return Vector2(broom.linear_velocity.x, broom.linear_velocity.z).length()


## GDD 3.2: flying never loses to a walk, not even without the turbo.
func _outruns_a_walk(broom: Broom) -> bool:
	var wizard: WizardPlayer = WizardPlayer.new()
	var walk_speed: float = wizard.walk_speed
	wizard.free()
	return _pace(broom) > walk_speed
