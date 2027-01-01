class_name SectorSignTests
extends RefCounted
## Whoever looks into a finished room of the market from any of its doors reads which sector
## it is, on a sign that faces them with nothing before it. Called by tests/run_tests.gd.
## Intent: issue 89 (placas de setor visíveis pelas portas conectadas) and docs/progress/m4.md
## M4.5a. How big the letters are is checked by tests/sign_board_tests.gd.

## The words of each room.
const ROOMS: Dictionary[String, String] = {
	"module_02_entrance.tscn": "ENTRADA",
	"module_03_aisle_a.tscn": "CORREDOR A",
	"module_04_aisle_b.tscn": "CORREDOR B",
	"module_05_aisle_c.tscn": "CORREDOR C",
	"module_06_cold_storage.tscn": "CÂMARA FRIA",
	"module_07_stockroom.tscn": "ESTOQUE",
	"module_08_checkouts.tscn": "CAIXAS",
	"module_09_manager_office.tscn": "GERÊNCIA",
	"module_10_loading_dock.tscn": "DOCA DE CARGA",
}
## Where the eye of whoever comes stops: in the room before this one, as high as the camera.
const BEFORE_DOOR_M: float = 3.0
const EYE_M: float = 1.9
## Of the half of the words, sideways, which is looked for: the first letter and the last.
const EDGE: float = 0.95
## In front of the board, so that its own frame does not count.
const OFF_BOARD_M: float = 0.1
## Less than this from being seen edge on, the letters run into each other.
const FACING: float = 0.7
## No body of the game uses this layer.
const SEEN: int = 1 << 19


static func run(tree: SceneTree, equal: Callable) -> void:
	for file: String in ROOMS:
		var room: Node3D = (load(IslandModuleTests.FOLDER + file) as PackedScene).instantiate() as Node3D
		tree.root.add_child(room)
		_make_solid(room)
		await tree.physics_frame
		await tree.physics_frame
		var doors: Array[Node] = room.find_children("Connector_*", "Marker3D", false, false)
		var blind: Array = doors.filter(func(door: Marker3D) -> bool:
			var eye: Vector3 = door.position + door.position.normalized() * BEFORE_DOOR_M + Vector3.UP * EYE_M
			return not room.find_children("*", "SignBoard", true, false).any(
					func(sign_there: SignBoard) -> bool:
						return sign_there.title == ROOMS[file] and _is_read(sign_there, eye)))
		equal.call([doors.is_empty(), blind.map(room.get_path_to)], [false, []],
				"%s: \"%s\" is read from every door" % [file, ROOMS[file]])
		room.free()


## What is drawn and is not glass, as walls for the eye.
static func _make_solid(room: Node3D) -> void:
	var walls: ConcavePolygonShape3D = ConcavePolygonShape3D.new()
	walls.backface_collision = true
	walls.set_faces(SolidAsSeen.faces_of(room, func(paint: Material) -> bool:
		return not SolidAsSeen.is_glass(paint)))
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = walls
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = SEEN
	body.add_child(shape)
	room.add_child(body)


static func _is_read(board: SignBoard, eye: Vector3) -> bool:
	var words: Label3D = board.get_node(^"Title") as Label3D
	var out: Vector3 = board.global_basis.z
	if out.dot((eye - board.global_position).normalized()) < FACING:
		return false
	var half: Vector3 = board.global_basis.x * words.get_aabb().size.x * 0.5 * EDGE
	return [-1.0, 0.0, 1.0].all(func(side: float) -> bool:
		var letter: Vector3 = words.global_position + half * side + out * OFF_BOARD_M
		return board.get_world_3d().direct_space_state.intersect_ray(
				PhysicsRayQueryParameters3D.create(eye, letter, SEEN)).is_empty())
