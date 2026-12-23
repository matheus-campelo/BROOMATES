class_name CrateImpact
extends VfxEffect
## Impacto de caixa: lascas de madeira (caixinhas) + nuvem de poeira.
##
## Arvore: CrateImpact (Node3D, posicionar no ponto de contato)
##         |- Chips (GPUParticles3D one-shot, BoxMesh com rotacao/gravidade)
##         '- Dust (GPUParticles3D one-shot, poeira macia)
## API: play(intensity) com intensity ~ forca da batida (0.3 toque, 1 queda
##      de caixa, 2 arremesso forte); burst_along(normal, intensity)
##      orienta as lascas na direcao do ricochete.

var _chips: GPUParticles3D
var _dust: GPUParticles3D


func _build() -> void:
	_chips = _make_emitter(&"Chips", tuning.crate_chip_amount,
			tuning.crate_lifetime_sec, true)
	var chip_process: ParticleProcessMaterial = _make_process(
			Vector3.UP, 55.0, tuning.crate_speed, Vector3(0.0, -9.8, 0.0),
			tuning.crate_chip_color, 0.4)
	chip_process.angular_velocity_min = -540.0
	chip_process.angular_velocity_max = 540.0
	chip_process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	chip_process.emission_sphere_radius = 0.12
	_chips.process_material = chip_process
	var chip_mesh: BoxMesh = BoxMesh.new()
	var chip_size: float = tuning.crate_chip_size
	chip_mesh.size = Vector3(chip_size * 2.2, chip_size * 0.5, chip_size)
	chip_mesh.material = _solid_material(tuning.crate_chip_color, 0.0)
	_chips.draw_pass_1 = chip_mesh

	_dust = _make_emitter(&"Dust", tuning.crate_dust_amount,
			tuning.crate_lifetime_sec * 0.9, true)
	var dust_process: ParticleProcessMaterial = _make_process(
			Vector3.UP, 75.0, tuning.crate_speed * 0.45,
			Vector3(0.0, 0.4, 0.0), tuning.dust_color, 2.2)
	_dust.process_material = dust_process
	_dust.draw_pass_1 = _soft_quad(tuning.dust_size * 0.9, tuning.dust_color)


func play(intensity: float = 1.0) -> void:
	burst_along(Vector3.UP, intensity)


## Lascas ricocheteiam ao longo da normal do contato.
func burst_along(normal: Vector3, intensity: float = 1.0) -> void:
	var clamped: float = clampf(intensity, 0.1, 2.0)
	var direction: Vector3 = normal.normalized() \
			if normal.length_squared() > 0.001 else Vector3.UP
	var chip_process: ParticleProcessMaterial = \
			_chips.process_material as ParticleProcessMaterial
	chip_process.direction = direction
	for emitter: GPUParticles3D in [_chips, _dust]:
		emitter.amount_ratio = clampf(clamped, 0.1, 1.0)
		emitter.speed_scale = 0.6 + 0.55 * clamped
		emitter.restart()
	_finish_after(tuning.crate_lifetime_sec + 0.05)
