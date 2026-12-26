class_name EnemyDetour
extends RefCounted
## How an enemy gets past a wizard. Its path goes around the island, but not around them: it
## walks along whoever it touches, first by the side that is nearer to where it goes. Enemies
## walk through one another, or two that meet in a doorway would keep each other there.

## How long it tries one side before the other: the nearer one may end at a wall.
const SIDE_S: float = 2.0
## Leaning on them, or it lets go at once.
const LEAN: float = 0.4

## The way away from the wizard it touches, if any.
var from_wizard: Vector3 = Vector3.ZERO

var _side: float = 1.0
var _blocked_s: float = 0.0


## For a new path.
func start() -> void:
	_blocked_s = 0.0


func is_needed(way: Vector3) -> bool:
	return way.dot(from_wizard) < 0.0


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
