class_name RingGlow
extends VfxEffect
## Brilho do anel: aro emissivo pulsante + fagulhas ao atravessar.
##
## Arvore: RingGlow (Node3D, alinhar ao plano do anel da arena)
##         |- Halo (MeshInstance3D, TorusMesh emissivo)
##         '- Sparks (GPUParticles3D one-shot em anel)
## API: set_idle_glow(active) brilho ambiente respirando;
##      play(intensity) = pulso de passagem (escala + energia + fagulhas).
## Integracao: GreyboxArena.ring_passed -> play(); posicionar no anel.

var _halo: MeshInstance3D
var _halo_material: StandardMaterial3D
var _sparks: GPUParticles3D
var _idle: bool = false
var _pulse_tween: Tween = null
var _time: float = 0.0


func _build() -> void:
	_halo_material = _solid_material(tuning.ring_color,
			tuning.ring_idle_energy)
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = tuning.ring_radius - tuning.ring_tube
	torus.outer_radius = tuning.ring_radius + tuning.ring_tube
	torus.rings = 40
	torus.ring_segments = 10
	_halo = MeshInstance3D.new()
	_halo.name = "Halo"
	_halo.mesh = torus
	_halo.material_override = _halo_material
	# TorusMesh nasce no plano XZ; anel de passagem fica em pe (plano XY).
	_halo.rotation.x = PI * 0.5
	add_child(_halo)

	_sparks = _make_emitter(&"Sparks", tuning.ring_spark_amount, 0.6, true)
	var spark_process: ParticleProcessMaterial = _make_process(
			Vector3(0.0, 0.0, -1.0), 35.0, 3.2, Vector3(0.0, -2.0, 0.0),
			tuning.ring_color, 1.0)
	spark_process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	spark_process.emission_ring_axis = Vector3(0.0, 0.0, 1.0)
	spark_process.emission_ring_radius = tuning.ring_radius
	spark_process.emission_ring_inner_radius = tuning.ring_radius * 0.92
	spark_process.emission_ring_height = 0.05
	_sparks.process_material = spark_process
	_sparks.draw_pass_1 = _soft_quad(0.13, tuning.ring_color, 2.0)


## Brilho ambiente: energia oscila devagar (chama atencao p/ o anel).
func set_idle_glow(active: bool) -> void:
	_idle = active
	set_process(active)


func is_idle_glowing() -> bool:
	return _idle


## Pulso de passagem: halo expande e acende, fagulhas voam p/ frente.
func play(intensity: float = 1.0) -> void:
	var clamped: float = clampf(intensity, 0.2, 2.0)
	_sparks.amount_ratio = clampf(clamped, 0.1, 1.0)
	_sparks.restart()
	if _pulse_tween != null and _pulse_tween.is_valid():
		_pulse_tween.kill()
	_halo.scale = Vector3.ONE
	_halo_material.emission_energy_multiplier = tuning.ring_pulse_energy
	_pulse_tween = create_tween().set_parallel(true)
	_pulse_tween.tween_property(_halo, ^"scale",
			Vector3.ONE * (1.0 + 0.16 * clamped),
			tuning.ring_pulse_sec * 0.45).set_trans(Tween.TRANS_BACK)
	_pulse_tween.tween_property(_halo_material,
			^"emission_energy_multiplier", tuning.ring_idle_energy,
			tuning.ring_pulse_sec)
	_pulse_tween.chain().tween_property(_halo, ^"scale", Vector3.ONE,
			tuning.ring_pulse_sec * 0.55)
	_finish_after(tuning.ring_pulse_sec + 0.05)


func stop() -> void:
	super.stop()
	set_idle_glow(false)


func is_playing() -> bool:
	return super.is_playing() or (_pulse_tween != null
			and _pulse_tween.is_running())


func _process(delta: float) -> void:
	_time += delta
	if _pulse_tween != null and _pulse_tween.is_running():
		return
	var wave: float = 0.5 + 0.5 * sin(_time * 2.4)
	_halo_material.emission_energy_multiplier = lerpf(
			tuning.ring_idle_energy * 0.65, tuning.ring_idle_energy * 1.35,
			wave)
