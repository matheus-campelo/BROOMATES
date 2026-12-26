class_name BroomTurbo
extends VfxEffect
## What the broom leaves behind when it goes fast: smoke and gold stars from the bristles
## with the turbo on, and lines of wind around the rider at any high speed.
##
## Tree: BroomTurbo (Node3D, child of the broom, whose front is -Z)
##       |- Smoke (GPUParticles3D, soft puffs that swell and stay behind)
##       |- Stars (GPUParticles3D, solid stars that spin)
##       '- Speedlines (GPUParticles3D, streaks along the flight)
## API: set_turbo(active, ratio) is the smoke and the stars, and set_speed_ratio(ratio) the
## lines; ratio is how fast the broom goes, from drifting to full speed, not the charge.
## play(ratio) does both for 0.6 s.

const TAIL: Vector3 = Vector3(0.0, 0.05, 2.3)
## In front of the rider, so that the lines run past from there.
const LINES_FROM: Vector3 = Vector3(0.0, 0.5, -3.5)
## Slower than this, the lines only look like dirt.
const SPEEDLINE_MIN_RATIO: float = 0.45
## The turbo shows from the first moment, while the broom still gains speed.
const IGNITION: float = 0.4

var _smoke: GPUParticles3D
var _stars: GPUParticles3D
var _speedlines: GPUParticles3D
var _ratio: float = 0.0
var _speed_ratio: float = 0.0


func _build() -> void:
	var puffs: ParticleProcessMaterial = _make_dust_process(Vector3(0.0, 0.1, 1.0),
			14.0, tuning.turbo_speed, tuning.turbo_smoke_color)
	puffs.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	puffs.emission_sphere_radius = 0.2
	_smoke = _make_dust(&"Smoke", tuning.turbo_smoke_amount, tuning.turbo_lifetime_sec,
			false, puffs, tuning.turbo_smoke_size, tuning.turbo_smoke_color)
	_smoke.position = TAIL

	_stars = _make_emitter(&"Stars", tuning.turbo_star_amount, tuning.turbo_lifetime_sec, false)
	var spray: ParticleProcessMaterial = _make_process(Vector3(0.0, 0.25, 1.0), 55.0,
			tuning.turbo_speed * 1.5, Vector3(0.0, -3.0, 0.0), Color.WHITE)
	spray.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	spray.emission_sphere_radius = 0.3
	spray.angle_max = 360.0
	spray.angular_velocity_min = -260.0
	spray.angular_velocity_max = 260.0
	_scale_over_life(spray, 1.0, 0.0)
	_stars.process_material = spray
	var star: ArrayMesh = TumbleStars.make_star_mesh(tuning.turbo_star_size)
	var gold: StandardMaterial3D = _solid_material(tuning.star_color, tuning.star_energy)
	# Any other billboard ignores the spin of each particle.
	gold.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	gold.billboard_keep_scale = true
	star.surface_set_material(0, gold)
	_stars.draw_pass_1 = star
	_stars.position = TAIL

	_speedlines = _make_emitter(&"Speedlines", tuning.turbo_speedline_amount,
			tuning.turbo_lifetime_sec, false)
	var wind: ParticleProcessMaterial = _make_process(Vector3.UP, 0.0,
			tuning.turbo_speed * 2.0, Vector3.ZERO, tuning.turbo_line_color)
	wind.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	wind.emission_ring_axis = Vector3.UP
	wind.emission_ring_radius = 2.2
	wind.emission_ring_inner_radius = 1.2
	wind.emission_ring_height = 1.5
	_speedlines.process_material = wind
	# Solid: seen from behind the rider, a flat streak would show its edge or stand up.
	var line: CylinderMesh = CylinderMesh.new()
	line.top_radius = 0.02
	line.bottom_radius = 0.02
	line.height = 1.8
	line.radial_segments = 4
	line.rings = 1
	var white: StandardMaterial3D = _billboard_material(Color.WHITE, 0.0, false)
	white.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	line.material = white
	_speedlines.draw_pass_1 = line
	_speedlines.position = LINES_FROM
	# Up is where the lines are long and where they go: to the back of the broom.
	_speedlines.rotation.x = PI / 2.0


func set_turbo(active: bool, ratio: float = 1.0) -> void:
	_ratio = clampf(ratio, 0.0, 1.0) if active else 0.0
	for emitter: GPUParticles3D in [_smoke, _stars]:
		emitter.amount_ratio = lerpf(IGNITION, 1.0, _ratio)
		emitter.emitting = active and _ratio > 0.01


func set_speed_ratio(ratio: float) -> void:
	_speed_ratio = clampf(ratio, 0.0, 1.0)
	_speedlines.amount_ratio = _speed_ratio
	_speedlines.speed_scale = 0.7 + 0.9 * _speed_ratio
	_speedlines.emitting = _speed_ratio > SPEEDLINE_MIN_RATIO


func play(intensity: float = 1.0) -> void:
	set_turbo(true, intensity)
	set_speed_ratio(intensity)
	_finish_after(0.6)
	var timer: SceneTreeTimer = get_tree().create_timer(0.6)
	timer.timeout.connect(func() -> void: stop())


func stop() -> void:
	set_turbo(false)
	set_speed_ratio(0.0)


func turbo_ratio() -> float:
	return _ratio


func speedline_ratio() -> float:
	return _speed_ratio


func speedlines_emitting() -> bool:
	return _speedlines != null and _speedlines.emitting
