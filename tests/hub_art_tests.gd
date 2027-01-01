class_name HubArtTests
extends RefCounted
## No placeholder shape is left in the game, and no model hides the words of the places with their
## final art. Called by tests/run_tests.gd.
## Intent: docs/progress/m4.md M4.4a, "nenhuma forma provisória à vista na Ilha-Base; placas
## legíveis", M4.4b, "zero greybox visível nos módulos 1 a 5", the same for the rooms of M4.5a
## (issue 89), and for everything else that the players see (issue 79).

const SCENES: Array[PackedScene] = [
	preload("res://scenes/main/arena_base.tscn"),
	preload("res://scenes/main/skylight_shop.tscn"),
	preload("res://scenes/main/flight_sign.tscn"),
	preload("res://scenes/main/local_training.tscn"),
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
const GAME: String = "res://scenes/"
const FLOOR: String = "A flat floor, whose tiles the arena_floor shader draws"
const REFERENCE: String = "Never shown: PaletteTests reads the finish of its material"
const MARK: String = "A mark of where to aim or to pull, drawn over the world, and no thing in it"
const CORD: String = "A thin cord that code stretches from end to end"
const FALLBACK: String = "Only there when the model of the wizard does not load"
const BENCH: String = "A test bench for the broom, which the game never opens"
const EFFECT: String = "Light or particles that are gone in a moment"
## Every engine shape that stays, and why no model takes its place. In a scene it goes by its
## node, in a script by its class. Any other one is a placeholder.
const KEPT: Dictionary[String, String] = {
	"main/arena_base.tscn GreyboxFloor/FloorMainMesh": FLOOR,
	"main/arena_base.tscn GreyboxFloor/FloorSouthWestMesh": FLOOR,
	"main/arena_base.tscn GreyboxFloor/FloorSouthEastMesh": FLOOR,
	"main/arena_base.tscn GreyboxFloor/FloorSouthStripMesh": FLOOR,
	"main/arena_base.tscn ReferenceCrate/MeshInstance3D": REFERENCE,
	"main/arena_base.tscn ReferenceBarrel/MeshInstance3D": REFERENCE,
	"main/arena_base.tscn ReferenceBall/MeshInstance3D": REFERENCE,
	"objects/grimoire.tscn Halo": "A glow without thickness, whose shader is the art",
	"objects/loot/portable_generator.tscn Use/Bulb": "A bulb the size of a cherry: its final form is a ball",
	"player/aim_ring.tscn Ring": MARK,
	"player/aim_ring.tscn TickN": MARK,
	"player/aim_ring.tscn TickS": MARK,
	"player/aim_ring.tscn TickE": MARK,
	"player/aim_ring.tscn TickW": MARK,
	"player/hat_parachute.tscn Cords/FrontLeft": CORD,
	"player/hat_parachute.tscn Cords/FrontRight": CORD,
	"player/hat_parachute.tscn Cords/BackLeft": CORD,
	"player/hat_parachute.tscn Cords/BackRight": CORD,
	"player/wizard_greybox.gd CapsuleMesh": FALLBACK,
	"player/wizard_greybox.gd SphereMesh": FALLBACK,
	"player/wizard_greybox.gd CylinderMesh": FALLBACK,
	"traps/conveyor.tscn Belt": "A flat belt between the rails of its model, whose moving shader is the art",
	"traps/industrial_fan.tscn Lamp": "A bulb in its model's socket, which code lights: its final form is a ball",
	"vehicles/broom_seat.tscn Mesh": "Never shown: the probe of the broom finds the seat by it",
	"vehicles/broom_test.tscn Floor/MeshInstance3D": BENCH,
	"vehicles/broom_test.tscn LookDev/Puddle": BENCH,
	"vehicles/broom_test.tscn LookDev/SmallPuddle": BENCH,
	"vehicles/pull_arrows.tscn Arrow1/HeadMesh": MARK,
	"vehicles/pull_arrows.tscn Arrow1/TailMesh": MARK,
	"vehicles/pull_arrows.tscn Arrow2/HeadMesh": MARK,
	"vehicles/pull_arrows.tscn Arrow2/TailMesh": MARK,
	"vehicles/pull_arrows.tscn Arrow3/HeadMesh": MARK,
	"vehicles/pull_arrows.tscn Arrow3/TailMesh": MARK,
	"vehicles/pull_arrows.tscn Arrow4/HeadMesh": MARK,
	"vehicles/pull_arrows.tscn Arrow4/TailMesh": MARK,
	"vehicles/pull_arrows.tscn NetMesh": MARK,
	"vehicles/winch.tscn Rope": CORD,
	"vfx/abyss_return_splash.gd TorusMesh": EFFECT,
	"vfx/cargo_burst.gd BoxMesh": EFFECT,
	"vfx/ring_glow.gd TorusMesh": EFFECT,
	"vfx/spell_float_aura.gd TorusMesh": EFFECT,
	"vfx/spell_magnet_field.gd TorusMesh": EFFECT,
	"vfx/spell_magnet_field.gd BoxMesh": EFFECT,
	"vfx/spell_push_wave.gd TorusMesh": EFFECT,
	"vfx/spell_push_wave.gd CapsuleMesh": EFFECT,
	"vfx/vfx_altar_channel.gd SphereMesh": EFFECT,
	"vfx/vfx_altar_channel.gd TorusMesh": EFFECT,
	"vfx/vfx_effect.gd QuadMesh": EFFECT,
	"vfx/vfx_fragile_impact.gd BoxMesh": EFFECT,
	"vfx/vfx_swarm.gd SphereMesh": EFFECT,
	"vfx/wind_line.tres": EFFECT,
	"world/asset_gallery.tscn Floor": FLOOR,
	"world/standing_mirror.tscn Glass": "A flat glass in its model's frame, whose picture is the art",
	"world/star_map.tscn Chart": "A flat chart on its model's table, whose shader is the art",
}
## How far before the words nothing may stand.
const CLEAR_M: float = 0.1


static func run(equal: Callable) -> void:
	var shapes: Array[String] = _shapes_in(GAME)
	for shape: String in shapes:
		if not KEPT.has(shape):
			print("Placeholder: ", shape)
	equal.call(shapes.filter(func(shape: String) -> bool: return not KEPT.has(shape)), [],
			"Only models and the shapes of KEPT are seen in the game")
	equal.call(KEPT.keys().filter(func(shape: String) -> bool: return not shapes.has(shape)), [],
			"Every shape of KEPT is still in the game")
	for scene: PackedScene in SCENES:
		var root: Node3D = scene.instantiate() as Node3D
		var drawn: Array[Node] = root.find_children("*", "MeshInstance3D", true, false)
		var hidden: Array[String] = []
		for label: Node in root.find_children("*", "Label3D", true, false):
			if not (label as Label3D).text.is_empty() and drawn.any(_stands_before.bind(SignBoardTests.under(root, label as Node3D), root)):
				hidden.append(str(root.get_path_to(label)))
		equal.call(hidden, [] as Array[String],
				"No model hides the words of %s" % scene.resource_path.get_file())
		root.free()


## The engine's own shapes, which scenes hold in any property and scripts make.
static func _shapes_in(folder: String) -> Array[String]:
	var shapes: Array[String] = []
	for entry: String in ResourceLoader.list_directory(folder):
		var path: String = folder + entry
		var place: String = path.trim_prefix(GAME)
		if entry.ends_with("/"):
			shapes.append_array(_shapes_in(path))
		elif entry.ends_with(".gd"):
			for made: RegExMatch in RegEx.create_from_string("(\\w+)\\.new\\(").search_all(FileAccess.get_file_as_string(path)):
				if _is_shape(made.get_string(1)) and not shapes.has(place + " " + made.get_string(1)):
					shapes.append(place + " " + made.get_string(1))
		elif entry.ends_with(".tres") and load(path) is PrimitiveMesh:
			shapes.append(place)
		elif entry.ends_with(".tscn"):
			var state: SceneState = (load(path) as PackedScene).get_state()
			for node: int in state.get_node_count():
				if _holds_shape(state, node):
					shapes.append(place + " " + str(state.get_node_path(node)).trim_prefix("./"))
	return shapes


static func _holds_shape(state: SceneState, node: int) -> bool:
	if _is_shape(state.get_node_type(node)):
		return true
	for property: int in state.get_node_property_count(node):
		var value: Variant = state.get_node_property_value(node, property)
		if value is MultiMesh:
			value = (value as MultiMesh).mesh
		if value is PrimitiveMesh:
			return true
	return false


static func _is_shape(type: StringName) -> bool:
	return ClassDB.is_parent_class(type, &"PrimitiveMesh") or ClassDB.is_parent_class(type, &"CSGShape3D")


static func _stands_before(node: MeshInstance3D, words: Transform3D, root: Node3D) -> bool:
	var seen: Transform3D = SignBoardTests.under(root, node).affine_inverse() * words
	return not node.mesh.generate_triangle_mesh().intersect_segment(
			seen.origin, seen * Vector3(0.0, 0.0, CLEAR_M)).is_empty()
