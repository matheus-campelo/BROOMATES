class_name TurboTrail
extends VfxEffect
## Rastro + speedlines do turbo da vassoura (filho da vassoura, popa em +Z;
## frente da vassoura e -Z, ver broom.gd).
##
## Arvore: TurboTrail (Node3D)
##         |- Trail (GPUParticles3D continuo, fagulhas magicas p/ tras)
##         '- Speedlines (GPUParticles3D continuo, riscos alongados)
## API: set_turbo(active, ratio) = rastro (ratio = VELOCIDADE normalizada,
## nao carga do turbo); set_speed_ratio(ratio) = speedlines proporcionais
## a velocidade real, mesmo sem turbo (mergulho/deriva rapida);
## play(ratio) = pulso de 0.6s nos dois canais.

var _trail: GPUParticles3D
var _speedlines: GPUParticles3D
var _ratio: float = 0.0
var _speed_ratio: float = 0.0
## Abaixo disso speedline vira ruido visual: so emite em voo rapido.
const SPEEDLINE_MIN_RATIO: float = 0.45


func _build() -> void:
	_trail = _make_emitter(&"Trail", tuning.turbo_trail_amount,
			tuning.turbo_lifetime_sec, false)
	var trail_process: ParticleProcessMaterial = _make_process(
			Vector3(0.0, 0.08, 1.0), 13.0, tuning.turbo_speed,
			Vector3.ZERO, tuning.turbo_color, 1.2)
	trail_process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	trail_process.emission_sphere_radius = 0.14
	_trail.process_material = trail_process
	_trail.draw_pass_1 = _soft_quad(tuning.turbo_size, tuning.turbo_color, 1.4)
	_trail.local_coords = false

	_speedlines = _make_emitter(&"Speedlines",
			tuning.turbo_speedline_amount, tuning.turbo_lifetime_sec * 0.55,
			false)
	var line_process: ParticleProcessMaterial = _make_process(
			Vector3(0.0, 0.0, 1.0), 4.0, tuning.turbo_speed * 1.9,
			Vector3.ZERO, Color(1.0, 1.0, 1.0, 0.55), 0.0)
	line_process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	line_process.emission_ring_axis = Vector3(0.0, 0.0, 1.0)
	line_process.emission_ring_radius = 1.15
	line_process.emission_ring_inner_radius = 0.55
	line_process.emission_ring_height = 0.4
	_speedlines.process_material = line_process
	_speedlines.draw_pass_1 = _streak_quad(0.025, 0.85,
			Color(1.0, 1.0, 1.0, 0.55))
	_speedlines.local_coords = false


## Rastro do turbo: ratio 0..1 = velocidade normalizada (quem chama
## converte m/s -> ratio; carga do turbo nao entra aqui).
func set_turbo(active: bool, ratio: float = 1.0) -> void:
	_ratio = clampf(ratio, 0.0, 1.0) if active else 0.0
	_trail.amount_ratio = maxf(_ratio, 0.05)
	_trail.speed_scale = 0.6 + 0.7 * _ratio
	_trail.emitting = active and _ratio > 0.01


## Speedlines proporcionais a velocidade: quantidade e ritmo escalam
## linear com o ratio; emite so acima do limiar de voo rapido.
func set_speed_ratio(ratio: float) -> void:
	_speed_ratio = clampf(ratio, 0.0, 1.0)
	_speedlines.amount_ratio = _speed_ratio
	_speedlines.speed_scale = 0.7 + 0.9 * _speed_ratio
	_speedlines.emitting = _speed_ratio > SPEEDLINE_MIN_RATIO


## Pulso curto (ex.: arranque do turbo), depois desliga sozinho.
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
