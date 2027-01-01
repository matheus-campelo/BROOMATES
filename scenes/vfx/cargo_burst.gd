class_name CargoBurst
extends VfxEffect
## Strips of packing paper tuck in, lift out or fly loose at the basket.
## Tree: VfxDirector > CargoBurst (Node3D) > Flecks (VfxSwarm)

enum Action { STOW, TAKE, SPILL }

const SPILL_FLECKS: int = 24

var _flecks: VfxSwarm
var _action: Action
var _run: Tween


func _build() -> void:
	var strip: BoxMesh = BoxMesh.new()
	strip.size = Vector3(0.065, 0.18, 0.035)
	_flecks = VfxSwarm.new(strip, tuning.scaled_amount(SPILL_FLECKS))
	_flecks.name = &"Flecks"
	add_child(_flecks)
	visible = false


func scatter(action: Action) -> void:
	_action = action
	play()


func play(intensity: float = 1.0) -> void:
	stop()
	super(intensity)
	visible = true
	var spill: bool = _action == Action.SPILL
	var seconds: float = 0.68 if spill else 0.42
	_flecks.multimesh.visible_instance_count = tuning.scaled_amount(SPILL_FLECKS if spill else 10)
	_run = create_tween()
	_run.tween_method(_show_at, 0.0, 1.0, seconds)
	_run.tween_callback(hide)
	_run.tween_callback(_notify_finished)


func is_playing() -> bool:
	return _run != null and _run.is_running()


func stop() -> void:
	if _run != null:
		_run.kill()
	visible = false


func _show_at(part: float) -> void:
	var count: int = _flecks.multimesh.visible_instance_count
	var size: float = smoothstep(0.0, 0.12, part) * (1.0 - smoothstep(0.6, 1.0, part))
	for index: int in count:
		var angle: float = TAU * index / count
		var radius: float = 0.54
		var height: float = 0.25
		var color: Color = tuning.ring_color
		match _action:
			Action.STOW:
				radius += 0.34 - 0.62 * part
				height += 0.52 * (1.0 - part)
			Action.TAKE:
				radius += 0.16 * part
				height += 0.91 * part
				color = tuning.lift_color
			Action.SPILL:
				radius += part * (0.75 + 0.28 * (index % 3))
				height += part * (3.9 + 0.48 * (index % 4) - 5.0 * part)
				color = tuning.fragile_spark_color
		var spin: Basis = Basis(Vector3.UP, angle) * Basis(Vector3.FORWARD, part * TAU + index)
		var center: Vector3 = Vector3(cos(angle) * radius, height, sin(angle) * radius)
		_flecks.place(index, Transform3D(spin.scaled_local(Vector3.ONE * size), center),
				Color.WHITE if index % 3 == 0 else color)
