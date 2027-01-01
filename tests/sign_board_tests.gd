class_name SignBoardTests
extends RefCounted
## The boards, posters and notes of the home island and of the market: the words stay on them,
## the big ones are read from afar, and nothing stands before them. Called by tests/run_tests.gd.
## Intent: docs/progress/m4.md M4.4a, "placas legíveis de 15 a 25 m, sem sobreposição", and
## issue 91, which asks it of the two framings of docs/golden_corner. Issue 89 asks for the name of
## the entrance to be read from the rooms beside it, and for a sign over each door of the aisles.

const SIGN: PackedScene = preload("res://scenes/world/sign_board.tscn")
const HOME: PackedScene = preload("res://scenes/world/hub_island.tscn")
const MARKET: PackedScene = preload("res://scenes/world/modules/module_01_parking_lot.tscn")
const ENTRANCE: PackedScene = preload("res://scenes/world/modules/module_02_entrance.tscn")
const AISLE_A: PackedScene = preload("res://scenes/world/modules/module_03_aisle_a.tscn")
const AISLE_B: PackedScene = preload("res://scenes/world/modules/module_04_aisle_b.tscn")
const AISLE_C: PackedScene = preload("res://scenes/world/modules/module_05_aisle_c.tscn")
const COLD: PackedScene = preload("res://scenes/world/modules/module_06_cold_storage.tscn")
const STOCK: PackedScene = preload("res://scenes/world/modules/module_07_stockroom.tscn")
const CHECKOUTS: PackedScene = preload("res://scenes/world/modules/module_08_checkouts.tscn")
const OFFICE: PackedScene = preload("res://scenes/world/modules/module_09_manager_office.tscn")
const DOCK: PackedScene = preload("res://scenes/world/modules/module_10_loading_dock.tscn")
const OTHERS: Array[PackedScene] = [
	preload("res://scenes/world/power_door.tscn"),
	preload("res://scenes/world/gallery_portal.tscn"),
	ENTRANCE, AISLE_A, AISLE_B, AISLE_C,
	COLD,
	STOCK,
	CHECKOUTS,
	OFFICE,
	DOCK,
]
const HEROES: Dictionary[PackedScene, Array] = {
	HOME: [^"Office/Sign", ^"Workshop/Board", ^"IslandSign/Board", ^"Radio/News"],
	MARKET: [^"Radio/News", ^"Shop/Marquee", ^"Shop/Entrance", ^"Totem/Sale"],
	ENTRANCE: [^"Signs/EntranceSouth", ^"Signs/EntranceNorth", ^"Signs/EntranceEast", ^"Signs/EntranceWest"],
	AISLE_A: [^"Dressing/SignSouth", ^"Dressing/SignNorth"],
	AISLE_B: [^"Dressing/SignSouth", ^"Dressing/SignNorth", ^"Dressing/SignEast"],
	AISLE_C: [^"Dressing/SignSouth", ^"Dressing/SignNorth", ^"Dressing/SignWest"],
	COLD: [^"Signs/SectorSouth", ^"Signs/SectorEast"],
	STOCK: [^"Signs/SectorSouth", ^"Signs/SectorNorth", ^"Signs/SectorWest"],
	CHECKOUTS: [^"Signs/SectorSouth", ^"Signs/SectorNorth", ^"Signs/SectorEast", ^"Signs/SectorWest"],
	OFFICE: [^"Signs/SectorSouth"],
	DOCK: [^"Signs/SectorSouth", ^"Signs/SectorWest"],
}
## Where the picture is taken from and what it looks at.
const FRAMINGS: Dictionary[PackedScene, Array] = {
	HOME: [Vector3(-3.4, 1.5, 9.4), Vector3(0.6, 1.9, 20.0)],
	MARKET: [Vector3(-9.0, 1.5, -5.0), Vector3(1.0, 4.0, -24.0)],
}
const FOV_DEG: float = 75.0
const ASPECT: float = 16.0 / 9.0
const SCREEN_PX: float = 1080.0
const FAR_M: float = 25.0
## Under this, a capital letter of the font is a smudge.
const READ_PX: float = 8.0
## Of Open Sans, which the engine writes with: a capital letter next to the size of the font.
const CAPITAL: float = 0.714
const NEAR_M: float = 0.001


static func run(tree: SceneTree, equal: Callable) -> void:
	await _test_any_words_fit(tree, equal)
	await _test_what_is_written_fits(tree, equal)
	_test_no_model_folds(equal)
	_test_read_from_afar(equal)
	await _test_nothing_stands_before_the_words(tree, equal)


## Whether all that the board says is inside it, and the title clear of what is under it.
## Words have a size only in the tree, a frame after they are set.
static func holds_its_words(board: SignBoard) -> bool:
	var title: Rect2 = _written(board.get_node(^"Title") as Label3D)
	var body: Rect2 = _written(board.get_node(^"Body") as Label3D)
	var inside: Rect2 = Rect2(-board.size * 0.5, board.size)
	return title.has_area() != board.title.is_empty() and body.has_area() != board.body.is_empty() \
			and inside.encloses(title) and inside.encloses(body) \
			and title.intersection(body).size.y < NEAR_M


static func _test_any_words_fit(tree: SceneTree, equal: Callable) -> void:
	var board: SignBoard = SIGN.instantiate() as SignBoard
	tree.root.add_child(board)
	var off: Array[String] = []
	for words: Array in [["CAIXA", ""], ["", "sem título\nem duas linhas"],
			["OI", "uma frase bem mais longa do que o título"],
			["UM TÍTULO MUITO MAIS LONGO DO QUE A PLACA", "a\nb\nc\nd"]]:
		for size: Vector2 in [Vector2(4.0, 0.6), Vector2(1.0, 2.5)]:
			board.size = size
			board.title = words[0]
			board.body = words[1]
			await tree.process_frame
			if not holds_its_words(board):
				off.append("%s on %s" % [words, size])
	equal.call(off, [], "Whatever a sign says stays inside its edge, and the title clear of the rest")
	var frame: AABB = (board.get_node(^"Frame") as MeshInstance3D).get_aabb()
	equal.call(Vector2(frame.size.x, frame.size.y).distance_to(board.size) < NEAR_M, true,
			"Its model is as big as the board: %s" % frame.size)
	board.free()


static func _test_what_is_written_fits(tree: SceneTree, equal: Callable) -> void:
	for scene: PackedScene in [HOME, MARKET] + OTHERS:
		var place: Node = await _placed(tree, scene)
		var boards: Array[Node] = place.find_children("*", "SignBoard", true, false)
		var wrong: Array[Node] = boards.filter(func(board: SignBoard) -> bool:
			return not holds_its_words(board))
		equal.call([boards.is_empty(), wrong.map(place.get_path_to)], [false, []],
				"The signs of %s hold their words" % place.name)
		place.free()


static func _test_no_model_folds(equal: Callable) -> void:
	var folded: Array = []
	for scene: PackedScene in [HOME, MARKET] + OTHERS:
		var place: Node = scene.instantiate()
		folded += place.find_children("*", "SignBoard", true, false).filter(_is_folded).map(
				func(board: Node) -> String: return "%s/%s" % [place.name, place.get_path_to(board)])
		place.free()
	equal.call(folded, [], "No model is folded by stretching it to the size of its board")


## Whether stretching turned a face of the model over.
static func _is_folded(board: SignBoard) -> bool:
	var arrays: Array = (board.get_node(^"Frame") as MeshInstance3D).mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var corners: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	return range(0, corners.size(), 3).any(func(first: int) -> bool:
		var a: Vector3 = points[corners[first]]
		var away: Vector3 = (points[corners[first + 1]] - a).cross(points[corners[first + 2]] - a)
		return away.normalized().dot(normals[corners[first]]) > 0.5)


static func _test_read_from_afar(equal: Callable) -> void:
	var px_per_m: float = SCREEN_PX / (2.0 * tan(deg_to_rad(FOV_DEG * 0.5)) * FAR_M)
	for scene: PackedScene in HEROES:
		var place: Node = scene.instantiate()
		for path: NodePath in HEROES[scene]:
			var title: Label3D = place.get_node(path).get_node(^"Title") as Label3D
			var capital_px: float = title.pixel_size * title.font_size * CAPITAL * px_per_m
			equal.call([capital_px >= READ_PX, title.visibility_range_end > FAR_M], [true, true],
					"\"%s\" is read from %d m, in letters of %.1f pixels" % [title.text, int(FAR_M), capital_px])
		place.free()


static func _test_nothing_stands_before_the_words(tree: SceneTree, equal: Callable) -> void:
	for scene: PackedScene in FRAMINGS:
		var place: Node3D = await _placed(tree, scene) as Node3D
		var eye: Transform3D = Transform3D(Basis.IDENTITY, FRAMINGS[scene][0]).looking_at(FRAMINGS[scene][1])
		var words: Dictionary[String, Rect2] = {}
		var altars: Dictionary[String, Rect2] = {}
		for node: Node in place.find_children("*", "GeometryInstance3D", true, false):
			var drawn: GeometryInstance3D = node as GeometryInstance3D
			var at: Transform3D = eye.affine_inverse() * under(place, drawn)
			var is_text: bool = drawn is Label3D and not (drawn as Label3D).text.is_empty()
			if (drawn.visibility_range_end > 0.0 and at.origin.length() > drawn.visibility_range_end) \
					or not (is_text or drawn.get_parent() is SpellAltar):
				continue
			var seen: Rect2 = _on_screen(at, drawn.get_aabb())
			if seen.has_area():
				(words if is_text else altars)[String(place.get_path_to(drawn))] = seen
		var crossed: Array[String] = []
		for text: String in words:
			for other: String in words.keys() + altars.keys():
				var its_own: bool = other.get_base_dir() == text.get_base_dir()
				if text != other and not its_own and words[text].intersects(words.get(other, altars.get(other))):
					crossed.append("%s and %s" % [text, other])
		equal.call([words.is_empty(), crossed], [false, []], "No words of %s run into others nor into an altar" % place.name)
		place.free()


static func _placed(tree: SceneTree, scene: PackedScene) -> Node:
	var place: Node = scene.instantiate()
	tree.root.add_child(place)
	await tree.process_frame
	return place


static func _written(label: Label3D) -> Rect2:
	var box: AABB = label.transform * label.get_aabb()
	return Rect2(box.position.x, box.position.y, box.size.x, box.size.y) if label.visible else Rect2()


## Where it is seen, from -1 to 1 each way; nothing behind the eye nor out of the picture.
static func _on_screen(at: Transform3D, box: AABB) -> Rect2:
	var half: float = tan(deg_to_rad(FOV_DEG * 0.5))
	var seen: Rect2 = Rect2()
	for corner: int in 8:
		var point: Vector3 = at * box.get_endpoint(corner)
		if point.z > -0.5:
			return Rect2()
		var flat: Vector2 = Vector2(point.x / ASPECT, point.y) / (-point.z * half)
		seen = Rect2(flat, Vector2.ZERO) if corner == 0 else seen.expand(flat)
	return seen.intersection(Rect2(-1.0, -1.0, 2.0, 2.0))


static func under(root: Node3D, node: Node3D) -> Transform3D:
	var place: Transform3D = Transform3D.IDENTITY
	while node != root:
		place = node.transform * place
		node = node.get_parent_node_3d()
	return place
