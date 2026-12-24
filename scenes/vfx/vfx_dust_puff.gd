class_name DustPuff
extends VfxEffect
## Poeira de pouso e de corrida (chao, ao redor dos pes/casco).
##
## Arvore: DustPuff (Node3D)
##         |- Burst (GPUParticles3D one-shot, anel radial rente ao chao)
##         '- RunTrail (GPUParticles3D continuo, chutado para tras de quem corre)
## API: play(intensity) = pouso (intensity ~ velocidade de queda/6);
##      set_running(active, velocity) = poeira de corrida sustentada.

var _burst: GPUParticles3D
var _run_trail: GPUParticles3D


func _build() -> void:
	var ring: ParticleProcessMaterial = _make_dust_process(Vector3.UP, 40.0,
			tuning.dust_speed * 0.45)
	ring.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	ring.emission_ring_axis = Vector3.UP
	ring.emission_ring_radius = 0.32
	ring.emission_ring_inner_radius = 0.10
	ring.emission_ring_height = 0.05
	ring.radial_velocity_min = tuning.dust_speed * 0.6
	ring.radial_velocity_max = tuning.dust_speed
	_burst = _make_dust(&"Burst", tuning.dust_burst_amount,
			tuning.dust_lifetime_sec, true, ring, tuning.dust_size * 0.8)

	var kick: ParticleProcessMaterial = _make_dust_process(
			Vector3(0.0, 0.35, 1.0), 28.0, tuning.dust_speed * 0.55)
	kick.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	kick.emission_sphere_radius = 0.16
	_run_trail = _make_dust(&"RunTrail", tuning.dust_run_amount,
			tuning.dust_lifetime_sec * 0.8, false, kick, tuning.dust_size * 0.8)
	# Rastro fica no mundo (nao acompanha o mago), senao vira nuvem grudada.
	_run_trail.local_coords = false


## Pouso: explosao radial; intensity escala quantidade e velocidade.
func play(intensity: float = 1.0) -> void:
	var clamped: float = clampf(intensity, 0.1, 2.0)
	_burst.amount_ratio = clampf(clamped, 0.1, 1.0)
	_burst.speed_scale = 0.7 + 0.45 * clamped
	_burst.restart()
	_finish_after(tuning.dust_lifetime_sec / _burst.speed_scale + 0.05)


## Corrida: emissao continua, chutada para tras de quem corre a `velocity`.
## Chamar a cada tick; desligar ao parar/pular/tombar.
func set_running(active: bool, velocity: Vector3 = Vector3.ZERO) -> void:
	_run_trail.emitting = active
	if active:
		_run_trail.rotation.y = atan2(-velocity.x, -velocity.z)


func is_running() -> bool:
	return _run_trail != null and _run_trail.emitting
