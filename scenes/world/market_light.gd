class_name MarketLight
extends Node
## Turns the light of the home island into the supermarket's along the last stretch of the
## way there, and back (docs/ART_DIRECTION.md section 3). It follows whoever is looking,
## so every screen has the light of the place it shows: inside the cold storage, its dark.
##
## Tree: OnlineWorld (graphics_preset.gd) > MarketLight, after the Route

signal cold_changed(is_cold: bool)

const Look: GDScript = preload("res://scenes/main/graphics_preset.gd")

const FAR_M: float = 170.0
const NEAR_M: float = 40.0
## Between the walls, the floor and the ceiling of a room of the group cold_rooms.
const COLD_INSIDE: AABB = AABB(Vector3(-7.5, -0.5, -7.5), Vector3(15.0, 5.0, 15.0))
## As thick as the walls: whoever stops in the doorway does not flicker between two lights.
const DOORWAY_M: float = 0.5
## Eyes take this long to get used to the other light, which hides the cut between them.
const ADAPT_SEC: float = 0.7

@export var island: Node3D

## How it is out there tonight: MARKET, or BLACKOUT when Blackout says so.
var mood: Look.Mood = Look.Mood.MARKET
## How far the storm has taken that towards a blackout, from 0 to 1.
var storm: float = 0.0

var _is_cold: bool = false
var _adapted: float = 1.0

@onready var _world: Node3D = get_parent() as Node3D


func _process(delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var is_cold: bool = _is_in_the_cold(camera.global_position)
	if is_cold != _is_cold:
		_is_cold = is_cold
		_adapted = 0.0
		_world.set(&"mood", Look.Mood.COLD if is_cold else Look.Mood.WARM)
		cold_changed.emit(is_cold)
	if _adapted < 1.0:
		_adapted = minf(_adapted + delta / ADAPT_SEC, 1.0)
		_world.call(&"dim", 1.0 - _adapted)
	if not is_cold:
		var from: Vector3 = camera.global_position - island.global_position
		from.z = maxf(from.z, 0.0)  # behind the landing the market goes on, in the same light
		_world.call(&"blend_market", smoothstep(FAR_M, NEAR_M, from.length()), mood, storm)


func _is_in_the_cold(eye: Vector3) -> bool:
	var inside: AABB = COLD_INSIDE.grow(DOORWAY_M) if _is_cold else COLD_INSIDE
	return get_tree().get_nodes_in_group(&"cold_rooms").any(func(room: Node3D) -> bool:
		return inside.has_point(room.to_local(eye)))
