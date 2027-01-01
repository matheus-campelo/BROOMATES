class_name HubArtTests
extends RefCounted
## The places with their final art have no placeholder left, and no model hides their words.
## Called by tests/run_tests.gd.
## Intent: docs/progress/m4.md M4.4a, "nenhuma forma provisória à vista na Ilha-Base; placas
## legíveis", M4.4b, "zero greybox visível nos módulos 1 a 5", and the same for the rooms of M4.5a
## (issue 89).

const SCENES: Array[PackedScene] = [
	preload("res://scenes/world/hub_island.tscn"),
	preload("res://scenes/world/dock.tscn"),
	preload("res://scenes/world/village_green.tscn"),
	preload("res://scenes/world/power_door.tscn"),
	preload("res://scenes/world/sale_counter.tscn"),
	preload("res://scenes/world/cosmetic_stand.tscn"),
	preload("res://scenes/world/broom_stand.tscn"),
	preload("res://scenes/world/crt_screen.tscn"),
	preload("res://scenes/world/gallery_portal.tscn"),
	preload("res://scenes/world/modules/module_01_parking_lot.tscn"),
	preload("res://scenes/world/modules/module_02_entrance.tscn"),
	preload("res://scenes/world/modules/module_03_aisle_a.tscn"),
	preload("res://scenes/world/modules/module_04_aisle_b.tscn"),
	preload("res://scenes/world/modules/module_05_aisle_c.tscn"),
	preload("res://scenes/world/modules/module_06_cold_storage.tscn"),
	preload("res://scenes/world/modules/module_07_stockroom.tscn"),
	preload("res://scenes/world/modules/module_08_checkouts.tscn"),
	preload("res://scenes/world/modules/module_09_manager_office.tscn"),
	preload("res://scenes/world/modules/module_10_loading_dock.tscn"),
]
## How far before the words nothing may stand.
const CLEAR_M: float = 0.1


static func run(equal: Callable) -> void:
	for scene: PackedScene in SCENES:
		var root: Node3D = scene.instantiate() as Node3D
		var drawn: Array[Node] = root.find_children("*", "MeshInstance3D", true, false)
		var shapes: Array[String] = []
		for node: Node in drawn:
			if _is_placeholder(node as MeshInstance3D):
				shapes.append(str(root.get_path_to(node)))
		equal.call(shapes, [] as Array[String],
				"Only models are seen in %s" % scene.resource_path.get_file())
		var hidden: Array[String] = []
		for label: Node in root.find_children("*", "Label3D", true, false):
			if not (label as Label3D).text.is_empty() and drawn.any(_stands_before.bind(SignBoardTests.under(root, label as Node3D), root)):
				hidden.append(str(root.get_path_to(label)))
		equal.call(hidden, [] as Array[String],
				"No model hides the words of %s" % scene.resource_path.get_file())
		root.free()


## A flat picture with a shader is a screen, a mirror or a veil, which no model replaces.
static func _is_placeholder(node: MeshInstance3D) -> bool:
	return node.mesh is PrimitiveMesh \
			and not (node.mesh is QuadMesh and node.material_override is ShaderMaterial)


static func _stands_before(node: MeshInstance3D, words: Transform3D, root: Node3D) -> bool:
	var seen: Transform3D = SignBoardTests.under(root, node).affine_inverse() * words
	return not node.mesh.generate_triangle_mesh().intersect_segment(
			seen.origin, seen * Vector3(0.0, 0.0, CLEAR_M)).is_empty()
