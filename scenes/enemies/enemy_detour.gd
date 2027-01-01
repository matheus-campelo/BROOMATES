class_name EnemyDetour
extends RefCounted
## How an enemy gets past what its path knows nothing of. It goes around the island, but not
## around a wizard: it walks along whoever it touches, first by the side that is nearer to where
## it goes. What is loose it shoves ahead. Enemies walk through one another, or two that meet in
## a doorway would keep each other there. And it tells where no path leads back from.

## How long it tries one side before the other: the nearer one may end at a wall.
const SIDE_S: float = 2.0
## Leaning on them, or it lets go at once.
const LEAN: float = 0.4
const SHOVE_MPS: float = 2.5
## Farther than this from its post, the end of its way home is somewhere else.
const STRANDED_M: float = 1.5
## Higher than this over where its path starts, it stands on something the path knows nothing of.
const PERCHED_M: float = 0.6

## The way away from the wizard it touches, if any.
var from_wizard: Vector3 = Vector3.ZERO

var _side: float = 1.0
var _blocked_s: float = 0.0


## For a new path.
func start() -> void:
	_blocked_s = 0.0


func is_needed(way: Vector3) -> bool:
	return way.dot(from_wizard) < 0.0


## After each step. Loot, crates and carts go ahead of it, not aside: between two shelves a big
## one would jam. None of it breaks, or that noise would call back whoever made it.
func meet(enemy: CharacterBody3D, way: Vector3) -> void:
	way = way.normalized()
	from_wizard = Vector3.ZERO
	for index: int in enemy.get_slide_collision_count():
		var hit: KinematicCollision3D = enemy.get_slide_collision(index)
		for contact: int in hit.get_collision_count():
			if hit.get_collider(contact) is WizardPlayer:
				from_wizard = hit.get_normal(contact)
			var loose: SharedCrate = hit.get_collider(contact) as SharedCrate
			if loose == null:
				continue
			if loose is LootItem:
				(loose as LootItem).soften()
			loose.sleeping = false
			loose.linear_velocity += way * maxf(SHOVE_MPS - loose.linear_velocity.dot(way), 0.0)


static func is_cut_off(map: RID, from: Vector3, post: Vector3) -> bool:
	var way: PackedVector3Array = NavigationServer3D.map_get_path(map, from, post, true)
	return not way.is_empty() and (from.y - way[0].y > PERCHED_M
			or way[-1].distance_to(post) > STRANDED_M)


func past(way: Vector3, delta: float) -> Vector3:
	if not is_needed(way):
		return way
	var along: Vector3 = from_wizard.cross(Vector3.UP).normalized()
	if _blocked_s <= 0.0:
		_side = 1.0 if along.dot(way) >= 0.0 else -1.0
	_blocked_s += delta
	if _blocked_s > SIDE_S:
		_blocked_s = 0.001
		_side = -_side
	return (along * _side - from_wizard * LEAN).normalized()
