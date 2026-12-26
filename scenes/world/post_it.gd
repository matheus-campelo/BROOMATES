class_name PostIt
extends Node3D
## A note that Barnabé, of class 42, left where he learned something (GDD 1.2.1).
##
## Tree: PostIt (Node3D, post_it.tscn), its back on the wall, facing +Z
##       '- Paper (MeshInstance3D), Words (Label3D)

const SIGNED: String = "\nBarnabé, T. 42"

@export_multiline var words: String


func _ready() -> void:
	($Words as Label3D).text = words + SIGNED
