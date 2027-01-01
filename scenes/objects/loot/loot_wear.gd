class_name LootWear
extends RefCounted
## How a piece of loot shows what hits took from it (GDD 3.3): as new, worn by any loss, or
## scrap once nothing is left. Every computer reads it from the integrity, which travels
## with the piece (CONTRACTS 7.5).
##
## The model has nodes whose names end in the look they belong to, and the rest is in all
## three (tools/blender/loot_props/wear.py). Each look is joined when the piece is dressed,
## because MeshMerge waits for the graphics card: a hit only changes which one is drawn.
##
## Tree: the parent of each Model of the piece > Whole, Worn and Scrap (Node3D > the meshes
##       of MeshMerge), in the place of that Model

enum Look { WHOLE, WORN, SCRAP }

const NAMES: Array[String] = ["Whole", "Worn", "Scrap"] # untranslated: node names

## The three looks of a kind share most shapes, and each night brings the same kinds.
static var _shapes: Dictionary[Mesh, Dictionary] = {}

var _look: Look = Look.WHOLE
## All the Whole, then all the Worn and all the Scrap.
var _drawn: Array[Array] = [[], [], []]


## Joins the still pieces under root, and its Model once for each look.
func join(root: Node3D, show_m: float) -> void:
	var model: Node3D = root.get_node_or_null(^"Model") as Node3D
	if model != null:
		root.remove_child(model)
		for look: Look in Look.values():
			var one: Node3D = model.duplicate() as Node3D
			for part: Node in one.get_children():
				if not _is_in(part, look):
					part.free()
			one.name = NAMES[look]
			one.visible = look == _look
			root.add_child(one)
			MeshMerge.merge(one, [], show_m, 0, _shapes)
			_drawn[look].append(one)
			if look == Look.SCRAP:
				for mesh: Node in one.find_children("*", "MeshInstance3D", true, false):
					(mesh as MeshInstance3D).set_instance_shader_parameter(&"soot", 1.0)
		model.free()
	MeshMerge.merge(root, _every_look(), show_m, 0, _shapes)


func show_integrity(integrity: float) -> void:
	var look: Look = Look.WORN
	if integrity >= 1.0:
		look = Look.WHOLE
	elif integrity <= 0.0:
		look = Look.SCRAP
	if look == _look:
		return
	_look = look
	for other: Look in Look.values():
		for model: Node3D in _drawn[other]:
			model.visible = other == look


func _is_in(part: Node, look: Look) -> bool:
	return NAMES.all(func(ending: String) -> bool:
		return ending == NAMES[look] or not part.name.ends_with(ending))


func _every_look() -> Array[Node3D]:
	var all: Array[Node3D] = []
	for models: Array in _drawn:
		all.append_array(models)
	return all
