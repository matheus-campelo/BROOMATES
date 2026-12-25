class_name AltarChannelVfx
extends VfxEffect
## 3-second spell altar transcription VFX (M2.7d, ART_DIRECTION 4).
## Decoupled from M2.4 via duck-typed signal binding in attach_to().
##
## Tree: AltarChannelVfx (Node3D)
##       |- SpiralMotes (GPUParticles3D, 28 violet/indigo rising motes)
##       |- Burst (GPUParticles3D, 18 one-shot completion burst)
##       '- BaseRing (MeshInstance3D, emissive_arcane.tres)

const ALTAR_VFX_SCENE_PATH: String = "res://scenes/vfx/vfx_altar_channel.tscn"
const EMISSIVE_ARCANE: Material = preload("res://assets/materials/emissive_arcane.tres")
const SPIRAL_AMOUNT: int = 28
const BURST_AMOUNT: int = 18
const MOTES_COLOR: Color = Color(0.62, 0.38, 1.0, 0.92)
const RING_BASE_SCALE: float = 0.65
const RING_EXPAND_SCALE: float = 1.15

var _motes: GPUParticles3D = null
var _burst: GPUParticles3D = null
var _ring: MeshInstance3D = null
var _progress: float = 0.0
var _active: bool = false


func _build() -> void:
	_motes = _make_emitter(&"SpiralMotes", SPIRAL_AMOUNT, 1.15, false)
	var motes_proc: ParticleProcessMaterial = _make_process(
			Vector3.UP, 24.0, 1.65, Vector3(0.0, 0.45, 0.0), MOTES_COLOR, 0.6)
	motes_proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	motes_proc.emission_ring_axis = Vector3.UP
	motes_proc.emission_ring_radius = 0.85
	motes_proc.emission_ring_inner_radius = 0.55
	motes_proc.emission_ring_height = 0.12
	motes_proc.orbit_velocity_min = 0.55
	motes_proc.orbit_velocity_max = 0.85
	motes_proc.tangential_accel_min = 1.2
	motes_proc.tangential_accel_max = 2.0
	_motes.process_material = motes_proc
	_motes.draw_pass_1 = _soft_quad(0.16, MOTES_COLOR, 1.8)

	_burst = _make_emitter(&"Burst", BURST_AMOUNT, 0.65, true)
	var burst_proc: ParticleProcessMaterial = _make_process(
			Vector3.UP, 75.0, 4.2, Vector3(0.0, -2.0, 0.0), MOTES_COLOR, 1.8)
	_burst.process_material = burst_proc
	_burst.draw_pass_1 = _soft_quad(0.24, MOTES_COLOR, 2.4)

	_ring = MeshInstance3D.new()
	_ring.name = "BaseRing"
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.72
	torus.outer_radius = 0.86
	torus.rings = 24
	torus.ring_segments = 8
	_ring.mesh = torus
	_ring.material_override = EMISSIVE_ARCANE
	_ring.position = Vector3(0.0, 0.08, 0.0)
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.visible = false
	add_child(_ring)


func set_progress(ratio: float) -> void:
	_progress = clampf(ratio, 0.0, 1.0)
	if _ring != null:
		var scale_xz: float = RING_BASE_SCALE + _progress * RING_EXPAND_SCALE
		_ring.scale = Vector3(scale_xz, 1.0, scale_xz)
		_ring.visible = _active or _progress > 0.001
	if _motes != null and _active:
		_motes.amount_ratio = clampf(0.35 + 0.65 * _progress, 0.35, 1.0)
		_motes.speed_scale = 0.8 + 0.9 * _progress


func get_progress() -> float:
	return _progress


func play(intensity: float = 1.0) -> void:
	_active = true
	_finished_emitted = false
	if _motes != null:
		_motes.amount_ratio = clampf(intensity, 0.2, 1.0)
		_motes.emitting = true
	set_progress(_progress)


func stop() -> void:
	_active = false
	_progress = 0.0
	if _motes != null:
		_motes.emitting = false
	if _ring != null:
		_ring.visible = false
		_ring.scale = Vector3.ONE


func complete_burst() -> void:
	_active = false
	_progress = 0.0
	if _motes != null:
		_motes.emitting = false
	if _ring != null:
		_ring.visible = false
		_ring.scale = Vector3.ONE
	if _burst != null:
		_burst.restart()
	_finish_after(0.75)


func is_playing() -> bool:
	return _active or super()


## Duck-typed binding to any SpellAltar (avoids hard coupling to M2.4).
static func attach_to(altar: Node3D, tuning_data: VfxTuningData) -> AltarChannelVfx:
	if altar == null:
		return null
	var existing: AltarChannelVfx = altar.get_node_or_null(^"AltarChannelVfx") as AltarChannelVfx
	if existing != null:
		return existing
	var scene: PackedScene = load(ALTAR_VFX_SCENE_PATH) as PackedScene
	var vfx: AltarChannelVfx = scene.instantiate() as AltarChannelVfx
	vfx.name = "AltarChannelVfx"
	vfx.tuning = tuning_data
	altar.add_child(vfx)
	if altar.has_signal(&"channel_started"):
		altar.connect(&"channel_started", func(_a: Variant = null) -> void: vfx.play(1.0))
	if altar.has_signal(&"channel_progress"):
		altar.connect(&"channel_progress",
				func(_a: Variant, ratio: float) -> void: vfx.set_progress(ratio))
	if altar.has_signal(&"channel_completed"):
		altar.connect(&"channel_completed",
				func(_a: Variant = null, _s: Variant = null) -> void: vfx.complete_burst())
	if altar.has_signal(&"channel_cancelled"):
		altar.connect(&"channel_cancelled", func(_a: Variant = null) -> void: vfx.stop())
	return vfx
