class_name ArcaneHorn
extends Node3D
## The Arcane Horn on the broom's nose (GDD 3.2), for the pilot of a full crew of
## four. The host counts the blows; everybody hears each one.
##
## Tree: Broom > ArcaneHorn (Node3D, arcane_horn.tscn) > Bell (Node3D) > meshes,
##       joined by MeshMerge; Bulb

signal blown

const SQUASH_S: float = 0.09

var _blows: int = 0
## A guest that arrives late hears how many there were, not all of them again.
var _has_count: bool = false
var _cooldown_s: float = 0.0

@onready var _noise: NoiseSystemNode = get_node(^"/root/NoiseSystem")
@onready var _broom: Broom = get_parent() as Broom
@onready var _bell: Node3D = $Bell
@onready var _bulb: Node3D = $Bulb


func _ready() -> void:
	MeshMerge.merge(_bell)


func is_ready() -> bool:
	return _cooldown_s <= 0.0


## One byte is enough to notice a new one.
func get_blows() -> int:
	return _blows


## Host only. False while it still gets its breath back.
func blow() -> bool:
	if not is_ready():
		return false
	_blows = (_blows + 1) % 256
	_sound()
	_noise.emit_noise(global_position, NoiseSystemNode.DATA.horn_m, &"horn")
	return true


## On a guest's computer the host says how many there have been.
func show_blows(blows: int) -> void:
	var is_new: bool = _has_count and blows != _blows
	_has_count = true
	_blows = blows
	if is_new:
		_sound()


func _physics_process(delta: float) -> void:
	_cooldown_s = maxf(_cooldown_s - delta, 0.0)


func _sound() -> void:
	_cooldown_s = _broom.data.horn_cooldown_s
	var tween: Tween = create_tween()
	tween.tween_property(_bulb, ^"scale", Vector3(1.2, 1.2, 0.5), SQUASH_S)
	tween.parallel().tween_property(_bell, ^"scale", Vector3(1.35, 1.35, 1.15), SQUASH_S)
	tween.tween_property(_bulb, ^"scale", Vector3.ONE, SQUASH_S * 3.0)
	tween.parallel().tween_property(_bell, ^"scale", Vector3.ONE, SQUASH_S * 3.0)
	blown.emit()
