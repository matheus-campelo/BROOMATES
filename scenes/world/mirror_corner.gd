class_name MirrorCorner
extends Node3D
## Where the wizards dress, beside the Guild's office (GDD 4.1): the mirror, and the hats
## and beards of the group around whoever stands on the rug.
##
## Tree: HubIsland > MirrorCorner (Node3D, mirror_corner.tscn)
##       |- Rug, Hem (MeshInstance3D, joined by MeshMerge with every Wood)
##       |- StandingMirror
##       '- TrafficCone, ChefHat, TopHat, LeakyBucket, CurledMoustache, ShortBraid
##          (CosmeticStand)


## Each stand on its own would take as many draw calls as all of them joined.
func _ready() -> void:
	for wood: Node in find_children("Wood", "", true, false):
		wood.reparent(self)
	MeshMerge.merge(self)
