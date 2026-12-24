class_name FragileImpact
extends VfxEffect
## Impacto fragil: faiscas quentes, lascas de madeira e uma nuvem de poeira.
##
## Arvore: FragileImpact (Node3D, posicionar no ponto de contato)
##         |- Sparks (GPUParticles3D one-shot, riscos emissivos alinhados ao voo)
##         |- Chips (GPUParticles3D one-shot, BoxMesh com rotacao/gravidade)
##         '- Dust (GPUParticles3D one-shot, poeira macia)
## API: play(intensity) com intensity ~ forca da batida (0.3 toque, 1 queda
##      de caixa, 2 arremesso forte); burst_along(normal, intensity)
##      orienta faiscas e lascas na direcao do ricochete.

var _sparks: GPUParticles3D
var _chips: GPUParticles3D
var _dust: GPUParticles3D


func _build() -> void:
	_sparks = _make_emitter(&"Sparks", tuning.fragile_spark_amount,
			tuning.fragile_spark_lifetime_sec, true)
	var spark_process: ParticleProcessMaterial = _make_process(Vector3.UP, 62.0,
			tuning.fragile_spark_speed, Vector3(0.0, -7.0, 0.0),
			tuning.fragile_spark_color, 3.0)
	var cooling: Gradient = (spark_process.color_ramp as GradientTexture1D).gradient
	cooling.set_color(0, Color(1.0, 0.70, 0.20, 1.0))
	cooling.add_point(0.45, tuning.fragile_spark_color)
	_scale_over_life(spark_process, 1.0, 0.0)
	# From around the crate, whose own bulk hides the point where it touched.
	spark_process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	spark_process.emission_sphere_radius = 0.35
	_sparks.process_material = spark_process
	_sparks.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
	var streak: QuadMesh = _streak_quad(tuning.fragile_spark_size * 0.16,
			tuning.fragile_spark_size, tuning.fragile_spark_color)
	var glow: StandardMaterial3D = streak.material as StandardMaterial3D
	# transform_align already turns each streak: a billboard would undo it.
	glow.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	# An unshaded material ignores emission: above 1 the colour itself glows.
	glow.albedo_color = Color.WHITE * tuning.fragile_spark_energy
	_sparks.draw_pass_1 = streak

	_chips = _make_emitter(&"Chips", tuning.fragile_chip_amount,
			tuning.fragile_lifetime_sec, true)
	var chip_process: ParticleProcessMaterial = _make_process(
			Vector3.UP, 55.0, tuning.fragile_speed, Vector3(0.0, -9.8, 0.0),
			tuning.fragile_chip_color, 0.4)
	chip_process.angular_velocity_min = -540.0
	chip_process.angular_velocity_max = 540.0
	chip_process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	chip_process.emission_sphere_radius = 0.12
	_scale_over_life(chip_process, 1.0, 0.0)
	_chips.process_material = chip_process
	var chip_mesh: BoxMesh = BoxMesh.new()
	var chip_size: float = tuning.fragile_chip_size
	chip_mesh.size = Vector3(chip_size * 2.2, chip_size * 0.5, chip_size)
	chip_mesh.material = _solid_material(tuning.fragile_chip_color, 0.0)
	_chips.draw_pass_1 = chip_mesh

	_dust = _make_dust(&"Dust", tuning.fragile_dust_amount,
			tuning.fragile_lifetime_sec * 0.9, true,
			_make_dust_process(Vector3.UP, 75.0, tuning.fragile_speed * 0.45),
			tuning.dust_size * 0.9)


func play(intensity: float = 1.0) -> void:
	burst_along(Vector3.UP, intensity)


## Faiscas e lascas ricocheteiam ao longo da normal do contato.
func burst_along(normal: Vector3, intensity: float = 1.0) -> void:
	var clamped: float = clampf(intensity, 0.1, 2.0)
	var direction: Vector3 = normal.normalized() \
			if normal.length_squared() > 0.001 else Vector3.UP
	for emitter: GPUParticles3D in [_sparks, _chips]:
		(emitter.process_material as ParticleProcessMaterial).direction = direction
	for emitter: GPUParticles3D in _emitters:
		emitter.amount_ratio = clampf(clamped, 0.1, 1.0)
		emitter.speed_scale = 0.6 + 0.55 * clamped
		emitter.restart()
	_finish_after(tuning.fragile_lifetime_sec / _dust.speed_scale + 0.05)
