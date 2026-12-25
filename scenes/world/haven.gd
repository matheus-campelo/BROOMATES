class_name Haven
extends Node3D
## Somewhere the group can moor: the home island or the island of the night. Whatever
## falls on the way comes back to the points of the last one (Expedition).
##
## Tree: Haven (hub_island.tscn, or a module of the island with a pad)
##       '- SpawnPoints > SpawnPointP1..P4, BroomSpawnPoint, PropReturnPoint (Marker3D);
##          the training yard of the home island has its own, in GreyboxArena

## Everything between its edges and the air around it, from the haven's own origin.
@export var reach: AABB
@export var points: Node3D


func _ready() -> void:
	MeshMerge.merge(self)


func holds(at: Vector3) -> bool:
	return get_reach().has_point(at)


func get_reach() -> AABB:
	return global_transform * reach
