class_name PuzzlesProbe
extends ItemProbe
## ItemProbe for puzzles_check: also tells what each game shows and plays of the two
## puzzles that take a group, and where it has them and the high altar.

const SUNK_M: float = 0.04
const LEVEL_RAD: float = 0.1
const SLOW_FPS: int = 8

var _heard: Dictionary[StringName, int] = {}
var _book_solid_in_flight: bool = false


func _ready() -> void:
	super()
	get_node(^"/root/AudioManager").connect(&"sfx_played", func(id: StringName) -> void:
		_heard[id] = _heard.get(id, 0) + 1)


func plate_door() -> WeightPlateDoor:
	return get_tree().current_scene.get_node(^"PuzzleSync/WeightPlateDoor") as WeightPlateDoor


func seesaw() -> LaunchSeesaw:
	return get_tree().current_scene.get_node(^"PuzzleSync/LaunchSeesaw") as LaunchSeesaw


func high_altar() -> SpellAltar:
	return get_tree().current_scene.get_node(^"PuzzleSync/HighAltar") as SpellAltar


@rpc("authority", "call_remote", "reliable")
func slow_down() -> void:
	Engine.max_fps = SLOW_FPS


func _observe() -> Dictionary:
	var report: Dictionary = super()
	# CONTRACTS 7.5: even one solid tick lets the rising book act as a platform.
	# Check the physics pair regardless of whether the two paths happen to touch.
	if wizard().is_tumbled() and wizard() not in crate(BOOK).get_collision_exceptions():
		_book_solid_in_flight = true
	var leaf_m: float = (plate_door().get_node(^"Leaf") as Shutter).position.y
	var tilt: float = (seesaw().get_node(^"Board") as Node3D).rotation.x
	report.merge({
		"puzzles_at": [plate_door(), seesaw(), high_altar()].map(func(piece: Node3D) -> Vector3:
			return piece.global_position.snappedf(0.01)),
		"plates": range(3).filter(func(plate: int) -> bool:
			return plate_door()._plates[plate].position.y < -SUNK_M),
		"leaf": "shut" if is_zero_approx(leaf_m) else "open" if plate_door().is_open() else "moving",
		"lamp": _lamp_shown(plate_door()),
		"seesaw": "level" if absf(tilt) < LEVEL_RAD else "low end down" if tilt > 0.0 else "high end down",
		"high_altar": high_altar().state,
		"book_solid_in_flight": _book_solid_in_flight,
		"heard": _heard,
	})
	return report


func _lamp_shown(door: WeightPlateDoor) -> String:
	var shown: Material = (door.get_node(^"Trim/Lamp") as MeshInstance3D).material_override
	return {door.lamp_open: "open", door.lamp_closing: "closing", door.lamp_shut: "shut"}.get(shown, "off")
