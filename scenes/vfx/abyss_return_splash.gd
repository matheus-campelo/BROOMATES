class_name AbyssReturnSplash
extends VfxEffect
## Splash do retorno do abismo: coluna de fagulhas roxas + anel no chao
## marcando onde o corpo reapareceu (leitura imediata do teleporte).
##
## Arvore: AbyssReturnSplash (Node3D, posicionar no ponto de retorno)
##         |- Column (GPUParticles3D one-shot, sobe e cai)
##         '- GroundRing (MeshInstance3D, TorusMesh achatado que expande)
## API: play(intensity); integracao: GreyboxArena.body_returned(body,
##      return_point) -> posicionar em return_point e play().

var _column: GPUParticles3D
var _ring: MeshInstance3D
var _ring_material: StandardMaterial3D
var _ring_tween: Tween = null


func _build() -> void:
	_column = _make_emitter(&"Column", tuning.splash_amount,
			tuning.splash_lifetime_sec, true)
	var column_process: ParticleProcessMaterial = _make_process(
			Vector3.UP, 26.0, tuning.splash_speed, Vector3(0.0, -6.5, 0.0),
			tuning.splash_color, 0.6)
	column_process.emission_shape = \
			ParticleProcessMaterial.EMISSION_SHAPE_RING
	column_process.emission_ring_axis = Vector3.UP
	column_process.emission_ring_radius = 0.45
	column_process.emission_ring_inner_radius = 0.08
	column_process.emission_ring_height = 0.1
	_column.process_material = column_process
	_column.draw_pass_1 = _soft_quad(tuning.splash_size,
			tuning.splash_color, 1.6)

	_ring_material = _solid_material(tuning.splash_color, 2.4)
	_ring_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.92
	torus.outer_radius = 1.0
	torus.rings = 40
	torus.ring_segments = 8
	_ring = MeshInstance3D.new()
	_ring.name = "GroundRing"
	_ring.mesh = torus
	_ring.material_override = _ring_material
	_ring.position.y = 0.06
	_ring.scale = Vector3(0.2, 0.25, 0.2)
	_ring.visible = false
	add_child(_ring)


func play(intensity: float = 1.0) -> void:
	var clamped: float = clampf(intensity, 0.2, 2.0)
	_column.amount_ratio = clampf(clamped, 0.1, 1.0)
	_column.speed_scale = 0.75 + 0.4 * clamped
	_column.restart()
	if _ring_tween != null and _ring_tween.is_valid():
		_ring_tween.kill()
	_ring.visible = true
	_ring.scale = Vector3(0.2, 0.25, 0.2)
	var ring_color: Color = tuning.splash_color
	_ring_material.albedo_color = ring_color
	var faded: Color = ring_color
	faded.a = 0.0
	var target: float = tuning.splash_ring_radius * (0.8 + 0.3 * clamped)
	_ring_tween = create_tween().set_parallel(true)
	_ring_tween.tween_property(_ring, ^"scale",
			Vector3(target, 0.25, target), tuning.splash_lifetime_sec) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_ring_tween.tween_property(_ring_material, ^"albedo_color", faded,
			tuning.splash_lifetime_sec)
	_ring_tween.chain().tween_callback(func() -> void:
			_ring.visible = false)
	_finish_after(tuning.splash_lifetime_sec + 0.05)


func stop() -> void:
	super.stop()
	if _ring != null:
		_ring.visible = false


func is_playing() -> bool:
	return super.is_playing() or (_ring_tween != null
			and _ring_tween.is_running())
