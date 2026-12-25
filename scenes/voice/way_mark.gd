class_name WayMark
extends Control
## An arrow to where a sound comes from, as the camera sees it: up is straight ahead, and
## down is behind the player's back.

var place: Vector3 = Vector3.ZERO
var tint: Color = HudTheme.CREAM


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		queue_redraw()


## 0 is ahead and PI / 2 is to the right.
func get_turn() -> float:
	var ears: Camera3D = get_viewport().get_camera_3d()
	if ears == null:
		return 0.0
	var way: Vector3 = ears.global_basis.inverse() * (place - ears.global_position)
	return Vector2.UP.angle_to(Vector2(way.x, way.z))


func _draw() -> void:
	var unit: float = size.y / 24.0
	draw_set_transform(size * 0.5, get_turn(), Vector2.ONE * unit)
	var arrow: PackedVector2Array = [Vector2(0.0, -11.0), Vector2(9.0, 9.0),
			Vector2(0.0, 4.5), Vector2(-9.0, 9.0)]
	draw_colored_polygon(arrow, tint)
	arrow.append(arrow[0])
	draw_polyline(arrow, HudTheme.INK, 2.0, true)
