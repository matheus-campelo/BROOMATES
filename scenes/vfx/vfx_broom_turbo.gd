class_name BroomTurboVfx
extends TurboTrail
## Canonical broom turbo VFX (M2.7d, ART_DIRECTION 4). Extends TurboTrail so
## existing tests and VfxDirector keep the same API while adding fluffy toy
## smoke puffs behind the stern (+Z). Keeps total budget <= 54 particles.
##
## Tree: BroomTurboVfx (Node3D, named "TurboTrail" when mounted by VfxDirector)
##       |- Trail (GPUParticles3D, 24 magic sparks/stars)
##       |- Smoke (GPUParticles3D, 14 fluffy puffs)
##       '- Speedlines (GPUParticles3D, 16 streak lines)

const TRAIL_AMOUNT: int = 24
const SMOKE_AMOUNT: int = 14
const SPEEDLINE_AMOUNT: int = 16
const SMOKE_SIZE: float = 0.42
const SMOKE_LIFETIME_S: float = 0.58

var _smoke: GPUParticles3D = null


func _build() -> void:
	super()
	_trail.amount = tuning.scaled_amount(TRAIL_AMOUNT)
	_speedlines.amount = tuning.scaled_amount(SPEEDLINE_AMOUNT)
	var smoke_process: ParticleProcessMaterial = _make_dust_process(
			Vector3(0.0, 0.14, 1.0), 22.0, tuning.turbo_speed * 0.52)
	smoke_process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	smoke_process.emission_sphere_radius = 0.18
	_smoke = _make_dust(&"Smoke", SMOKE_AMOUNT, SMOKE_LIFETIME_S,
			false, smoke_process, SMOKE_SIZE)
	_smoke.local_coords = false


func set_turbo(active: bool, ratio: float = 1.0) -> void:
	super(active, ratio)
	if _smoke != null:
		_smoke.amount_ratio = maxf(_ratio, 0.1)
		_smoke.speed_scale = 0.65 + 0.65 * _ratio
		_smoke.emitting = active and _ratio > 0.01


func stop() -> void:
	super()
	if _smoke != null:
		_smoke.emitting = false


func is_smoke_emitting() -> bool:
	return _smoke != null and _smoke.emitting
