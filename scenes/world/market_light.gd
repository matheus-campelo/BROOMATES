class_name MarketLight
extends Node
## Turns the light of the home island into the supermarket's along the last stretch of the
## way there, and back (docs/ART_DIRECTION.md section 3). It follows whoever is looking,
## so every screen has the light of the place it shows.
##
## Tree: OnlineWorld (graphics_preset.gd) > MarketLight, after the Route

const FAR_M: float = 170.0
const NEAR_M: float = 40.0

@export var island: Node3D

@onready var _world: Node3D = get_parent() as Node3D


func _process(_delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null:
		var from: Vector3 = camera.global_position - island.global_position
		from.z = maxf(from.z, 0.0)  # behind the landing the market goes on, in the same light
		_world.call(&"blend_market", smoothstep(FAR_M, NEAR_M, from.length()))
