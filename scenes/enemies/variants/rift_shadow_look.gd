class_name RiftShadowLook
extends Node3D
## How the Rift Shadow floats, whispers and shrinks from the light, on every computer.
##
## Tree: RiftShadow (BaseEnemy) > Visual (this) > Model (enemy_rift_shadow.glb), Gloom (OmniLight3D)

const SHADOW: ShaderMaterial = preload("res://assets/materials/rift_shadow.tres")
const SHOW_M: float = 90.0
const WHISPER_S: float = 3.0
## The longest wave of the material's shader, in its stream_m.
const LONGEST_WAVE: float = 1.6
const FLOAT_M: float = 0.14
const SWAY_RAD: float = 0.07
## Two turns that never line up.
const RATES: Vector2 = Vector2(1.9, 1.3)
const LIT_SCALE: float = 0.78
const SHIVER_M: float = 0.05
const SHIVER_RATE: float = 47.0
## 1/s, both into the light and out of it.
const CHANGE_RATE: float = 5.0

var _out_s: float = 0.0
var _whisper_s: float = 0.0
## 1 while a light slows it.
var _dimmed: float = 0.0

@onready var _body: BaseEnemy = get_parent() as BaseEnemy
@onready var _gloom: OmniLight3D = $Gloom
@onready var _gloom_energy: float = _gloom.light_energy
@onready var _audio: AudioManagerNode = get_node(^"/root/AudioManager")
@onready var _drawn: MeshInstance3D = _join()


## Its pieces as one mesh. A shadow casts none, which is one draw call less.
func _join() -> MeshInstance3D:
	var model: Node3D = $Model
	for piece: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	MeshMerge.merge(model, [], SHOW_M)
	var joined: MeshInstance3D = model.get_child(-1) as MeshInstance3D
	joined.material_override = SHADOW
	# The engine's box for it does not know that the shader takes its limbs out of there.
	var stream_m: float = SHADOW.get_shader_parameter(&"stream_m")
	joined.extra_cull_margin = LONGEST_WAVE * stream_m
	return joined


func _process(delta: float) -> void:
	_out_s += delta
	_whisper_s -= delta
	if _whisper_s <= 0.0:
		_whisper_s = WHISPER_S
		_audio.play_at(&"rift_whisper", _body.global_position)
	var is_lit: bool = _body.state == BaseEnemy.State.STUNNED
	_dimmed = lerpf(_dimmed, 1.0 if is_lit else 0.0, 1.0 - exp(-CHANGE_RATE * delta))
	position = Vector3(sin(_out_s * SHIVER_RATE) * SHIVER_M * _dimmed, sin(_out_s * RATES.x) * FLOAT_M, 0.0)
	rotation.z = sin(_out_s * RATES.y) * SWAY_RAD
	scale = Vector3.ONE * lerpf(1.0, LIT_SCALE, _dimmed)
	_gloom.light_energy = _gloom_energy * (1.0 - _dimmed)
	_drawn.set_instance_shader_parameter(&"lit", _dimmed)
