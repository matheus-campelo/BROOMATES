class_name SignalMarks
extends Control
## One SignalBubble for each player that signals. It is always as big on the screen,
## seen through walls, and waits at the edge when what it is about is out of view.
##
## Tree: SignalMarks (Control) > one SignalBubble for each wizard

const BUBBLE_SCENE: PackedScene = preload("res://scenes/signals/signal_bubble.tscn")
## Clear of the texts of the HUD at the bottom and of the title at the top.
const MARGIN: Vector2 = Vector2(36.0, 96.0)
const GAP: float = 10.0
const TAIL: float = 26.0

var _bubbles: Dictionary[CharacterBody3D, SignalBubble] = {}


func show_signal(wizard: CharacterBody3D, said: SignalData, place: Vector3) -> void:
	if not _bubbles.has(wizard):
		_bubbles[wizard] = BUBBLE_SCENE.instantiate() as SignalBubble
		add_child(_bubbles[wizard])
		wizard.tree_exiting.connect(_drop.bind(wizard))
	_bubbles[wizard].pop_up(wizard, said, place)


func _drop(wizard: CharacterBody3D) -> void:
	_bubbles[wizard].queue_free()
	_bubbles.erase(wizard)


func _process(_delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var taken: Array[Rect2] = []
	for bubble: SignalBubble in _bubbles.values():
		if bubble.visible:
			_put(bubble, camera, taken)


## Over what it is about or, out of view, at the edge on that side. What is behind the
## camera waits along the bottom.
func _put(bubble: SignalBubble, camera: Camera3D, taken: Array[Rect2]) -> void:
	var half: Vector2 = bubble.get_half_size()
	var area: Rect2 = Rect2(Vector2.ZERO, size).grow_individual(
			-MARGIN.x, -MARGIN.y, -MARGIN.x, -MARGIN.y)
	var middle: Vector2 = area.get_center()
	var place: Vector3 = bubble.get_place()
	var seen: Vector3 = camera.global_transform.affine_inverse() * place
	var tip: Vector2 = Vector2.INF
	var way: Vector2 = Vector2(seen.x, seen.z).normalized()
	if seen.z < 0.0:
		tip = (get_global_transform_with_canvas().affine_inverse()
				* camera.unproject_position(place))
		way = middle.direction_to(tip)
	if area.grow_side(SIDE_TOP, -2.0 * half.y - TAIL).has_point(tip):
		way = Vector2.DOWN
	else:
		tip = middle + way * _reach(area.size * 0.5, way)
	var plate: Rect2 = Rect2(tip - way * (_reach(half, way) + TAIL) - half, half * 2.0)
	for other: Rect2 in taken:
		if plate.grow(GAP).intersects(other):
			plate.position.y = other.position.y - GAP - plate.size.y
	taken.append(plate)
	bubble.stand(plate.get_center(), tip)


## From the middle of a box of that half size to its side, that way.
func _reach(half: Vector2, way: Vector2) -> float:
	return minf(half.x / maxf(absf(way.x), 0.001), half.y / maxf(absf(way.y), 0.001))
