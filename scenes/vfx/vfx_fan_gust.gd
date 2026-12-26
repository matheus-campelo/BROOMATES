class_name FanGust
extends VfxEffect
## The wind of the industrial fan: lines that shoot out along -Z as far as it blows.
##
## Tree: FanGust (Node3D, vfx_fan_gust.tscn) > Lines (GPUParticles3D)

const WIND_LINE: Mesh = preload("res://scenes/vfx/wind_line.tres")
const LINES: int = 16
const LIFETIME_S: float = 0.5
const SPEED: float = 15.0
const COLOR: Color = Color(0.92, 0.98, 1.0, 0.8)
## Half the mouth of the fan.
const MOUTH_M: float = 0.5
const SHOW_M: float = 60.0

var _lines: GPUParticles3D


func _build() -> void:
	_lines = _make_emitter(&"Lines", LINES, LIFETIME_S, false)
	var wind: ParticleProcessMaterial = _make_process(Vector3.UP, 5.0, SPEED, Vector3.ZERO, COLOR)
	wind.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	wind.emission_box_extents = Vector3(MOUTH_M, 0.1, MOUTH_M)
	_lines.process_material = wind
	_lines.draw_pass_1 = WIND_LINE
	_lines.visibility_range_end = SHOW_M
	# Up is where the lines are long and where they go: out of the fan.
	_lines.rotation.x = -PI / 2.0


func set_blowing(is_blowing: bool) -> void:
	_lines.emitting = is_blowing
