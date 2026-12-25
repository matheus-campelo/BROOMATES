class_name MirrorCorner
extends Node3D
## Where the wizards dress, beside the Guild's office (GDD 4.1): the mirror, and the hats
## and beards of the group around whoever stands on the rug.
##
## Tree: HubIsland > MirrorCorner (Node3D, mirror_corner.tscn)
##       |- Rug, Hem (MeshInstance3D, joined by MeshMerge)
##       |- StandingMirror
##       '- TrafficCone, ChefHat, TopHat, LeakyBucket, CurledMoustache, ShortBraid
##          (CosmeticStand)


func _ready() -> void:
	MeshMerge.merge(self)
