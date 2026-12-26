class_name FanGust
extends VfxEffect
## Wind as lines that shoot out along -Z as far as it blows: the industrial fan, as it is,
## and with other sizes a gust of the crossing.
##
## Tree: FanGust (Node3D, vfx_fan_gust.tscn) > Lines (GPUParticles3D)

const WIND_LINE: Mesh = preload("res://scenes/vfx/wind_line.tres")
const COLOR: Color = Color(0.92, 0.98, 1.0, 0.8)
const SHOW_M: float = 60.0

@export var lines: int = 16
@export var line_size: float = 1.0
@export var lifetime_s: float = 0.5
## Half the mouth of the fan.
@export var mouth_m: float = 0.5
@export var reach_m: float = 7.5
@export var show_m: float = SHOW_M

var _lines: GPUParticles3D


func _build() -> void:
	_lines = _make_emitter(&"Lines", lines, lifetime_s, false)
	var wind: ParticleProcessMaterial = _make_process(
			Vector3.UP, 5.0, reach_m / lifetime_s, Vector3.ZERO, COLOR)
	wind.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	wind.emission_box_extents = Vector3(mouth_m, 0.1, mouth_m)
	wind.scale_min *= line_size
	wind.scale_max *= line_size
	_lines.process_material = wind
	_lines.draw_pass_1 = WIND_LINE
	_lines.visibility_range_end = show_m
	_lines.visibility_aabb = AABB(Vector3(-mouth_m, 0.0, -mouth_m),
			Vector3(mouth_m * 2.0, reach_m, mouth_m * 2.0)).grow(2.0)
	# Up is where the lines are long and where they go: out of the fan.
	_lines.rotation.x = -PI / 2.0


func set_blowing(is_blowing: bool, share: float = 1.0, speed: float = 1.0) -> void:
	_lines.emitting = is_blowing
	_lines.amount_ratio = share
	_lines.speed_scale = speed
