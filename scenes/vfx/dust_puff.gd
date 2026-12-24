class_name DustPuff
extends VfxEffect
## Poeira de pouso e de corrida (chao, ao redor dos pes/casco).
##
## Arvore: DustPuff (Node3D)
##         |- Burst (GPUParticles3D one-shot, anel radial rente ao chao)
##         '- RunTrail (GPUParticles3D continuo, emissao p/ tras/baixo)
## API: play(intensity) = pouso (intensity ~ velocidade de queda/6);
##      set_running(active, speed_ratio) = poeira de corrida sustentada.

var _burst: GPUParticles3D
var _run_trail: GPUParticles3D


func _build() -> void:
	_burst = _make_emitter(&"Burst", tuning.dust_burst_amount,
			tuning.dust_lifetime_sec, true)
	var burst_process: ParticleProcessMaterial = _make_process(
			Vector3.UP, 82.0, tuning.dust_speed, Vector3(0.0, 0.6, 0.0),
			tuning.dust_color, 2.4)
	burst_process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	burst_process.emission_ring_axis = Vector3.UP
	burst_process.emission_ring_radius = 0.32
	burst_process.emission_ring_inner_radius = 0.10
	burst_process.emission_ring_height = 0.05
	_burst.process_material = burst_process
	_burst.draw_pass_1 = _soft_quad(tuning.dust_size, tuning.dust_color)

	_run_trail = _make_emitter(&"RunTrail", tuning.dust_run_amount,
			tuning.dust_lifetime_sec * 0.8, false)
	var run_process: ParticleProcessMaterial = _make_process(
			Vector3(0.0, 0.35, 1.0), 28.0, tuning.dust_speed * 0.55,
			Vector3(0.0, 0.5, 0.0), tuning.dust_color, 1.8)
	run_process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	run_process.emission_sphere_radius = 0.16
	_run_trail.process_material = run_process
	_run_trail.draw_pass_1 = _soft_quad(tuning.dust_size * 0.8,
			tuning.dust_color)
	# Rastro fica no mundo (nao acompanha o mago), senao vira nuvem grudada.
	_run_trail.local_coords = false


## Pouso: explosao radial; intensity escala quantidade e velocidade.
func play(intensity: float = 1.0) -> void:
	var clamped: float = clampf(intensity, 0.1, 2.0)
	_burst.amount_ratio = clampf(clamped, 0.1, 1.0)
	_burst.speed_scale = 0.7 + 0.45 * clamped
	_burst.restart()
	_finish_after(tuning.dust_lifetime_sec + 0.05)


## Corrida: emissao continua proporcional a velocidade (0..1).
## Chamar a cada mudanca de estado; desligar ao parar/pular/tombar.
func set_running(active: bool, speed_ratio: float = 1.0) -> void:
	_run_trail.amount_ratio = clampf(speed_ratio, 0.05, 1.0)
	_run_trail.emitting = active


func is_running() -> bool:
	return _run_trail != null and _run_trail.emitting


func stop() -> void:
	super.stop()
