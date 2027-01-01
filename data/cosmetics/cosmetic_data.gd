class_name CosmeticData
extends Resource
## A hat or a beard that the group can have (GDD 6.3, CONTRACTS 4). The two that cost
## nothing and ask for nothing are what every wizard comes with.

@export var id: StringName
@export var display_name: String
## How a prompt points at it, as "esta cartola": Portuguese gender cannot be derived.
@export var called: String
## &"hat" or &"beard", the slots that fly off in a tumble.
@export var slot: StringName = &"hat"
@export var cost: int = 0
## What earns it, for one that no coins buy; empty for the others.
@export var unlock_hint: String = ""
## Drawn around the bone of its slot as the wizard stands, facing -Z. Null for what the
## wizard comes with, which is in the model.
@export var mesh_scene: PackedScene


## The hat or the beard, ready to wear or to show.
func make_piece() -> Node3D:
	var made: Node3D = mesh_scene.instantiate() as Node3D
	MeshMerge.merge(made)
	# With its scene's name, a duplicate() of it would load the separate pieces again.
	made.scene_file_path = ""
	return made
