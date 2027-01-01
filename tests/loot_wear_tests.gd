class_name LootWearTests
extends RefCounted
## How each piece of loot shows its price and its damage. Called by tests/run_tests.gd.
## Intent: docs/progress/m4.md M4.3a "valor da etiqueta igual ao dado do item" and "três
## estados de desgaste", driven by the integrity of docs/GDD.md 3.3, and issue 87: intact,
## damaged and scrap at 0 %, with no more draw calls for the damage.

const SHOW_M: float = 60.0
## The chest of the crossing has no price tag and breaks into nothing else.
const NO_TAG: StringName = &"balloon_chest"
const NO_PRICE: Dictionary = {}


## The arguments of equal are (actual, expected, label).
func run(tree: SceneTree, equal: Callable) -> void:
	for kind: ItemData in NightPool.KINDS:
		if kind.id == NO_TAG:
			continue
		var shape: Node3D = kind.mesh_scene.instantiate() as Node3D
		var tag: Node = shape.get_node(^"Model").find_child("*_tier_tag", false)
		equal.call((tag.get_meta(&"extras", NO_PRICE) as Dictionary).get("value"), kind.base_value,
				"The tag of %s has its price" % kind.id)
		tree.root.add_child(shape)
		_test_looks(shape, kind.id, equal)
		shape.free()


func _test_looks(shape: Node3D, id: StringName, equal: Callable) -> void:
	var wear: LootWear = LootWear.new()
	wear.join(shape, SHOW_M)
	var drawn: Array[Array] = []
	for integrity: float in [1.0, 0.99, 0.01, 0.0, 1.0]:
		wear.show_integrity(integrity)
		drawn.append(_drawn(shape))
	equal.call([drawn[0] != drawn[1], drawn[1] == drawn[2], drawn[2] != drawn[3], drawn[3] != drawn[0]],
			[true, true, true, true], "%s looks whole, worn by any loss, and scrap with nothing left" % id)
	equal.call(drawn[4] == drawn[0], true, "And whole again once mended")
	equal.call([drawn[1].size(), drawn[3].size()], [drawn[0].size(), drawn[0].size()],
			"And the damage of %s costs no draw call" % id)


## How many points each mesh that is drawn has, for what it shows.
func _drawn(shape: Node3D) -> Array[int]:
	var points: Array[int] = []
	for node: Node in shape.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		if mesh.is_visible_in_tree():
			points.append((mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	return points
