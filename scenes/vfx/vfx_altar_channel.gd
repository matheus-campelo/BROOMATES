class_name AltarChannel
extends VfxEffect
## The energy that climbs an altar during the 3 s of a copy: shards of the crystal wind up
## around the pedestal, and rings of light close in on the crystal, faster and faster.
##
## Tree: AltarChannel (Node3D, at the foot of the altar)
##       |- Shards (GPUParticles3D, turning with their node)
##       '- Wave0..WaveN (MeshInstance3D)
## API: set_progress(done), every frame: 0 is off, and 1 is the whole copy.

const ARCANE: Material = preload("res://assets/materials/emissive_arcane.tres")
const FLOOR_M: float = 0.2
const CRYSTAL_M: float = 1.8
const WIDE_M: float = 1.25
const NARROW_M: float = 0.3

var _shards: GPUParticles3D
var _waves: Array[MeshInstance3D] = []
var _done: float = 0.0
var _climb: float = 0.0


func _build() -> void:
	_shards = _make_emitter(&"Shards", tuning.altar_mote_amount,
			tuning.altar_mote_lifetime_sec, false)
	_shards.local_coords = true
	_shards.position.y = FLOOR_M
	var rise: ParticleProcessMaterial = _make_process(Vector3.UP, 4.0,
			2.6, Vector3.ZERO, Color.WHITE)
	rise.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	rise.emission_ring_axis = Vector3.UP
	rise.emission_ring_radius = 1.0
	rise.emission_ring_inner_radius = 0.75
	rise.emission_ring_height = 0.1
	rise.radial_velocity_min = -0.4
	rise.radial_velocity_max = -0.4
	_scale_over_life(rise, 1.0, 0.0)
	_shards.process_material = rise
	var shard: SphereMesh = SphereMesh.new()
	shard.radius = tuning.altar_mote_size
	shard.height = tuning.altar_mote_size * 3.4
	shard.radial_segments = 4
	shard.rings = 1
	shard.material = ARCANE
	_shards.draw_pass_1 = shard

	var hoop: TorusMesh = TorusMesh.new()
	hoop.inner_radius = 0.95
	hoop.outer_radius = 1.0
	hoop.rings = 32
	hoop.ring_segments = 4  # it glows: nobody sees that the tube is square
	hoop.material = ARCANE
	for index: int in tuning.altar_wave_count:
		var wave: MeshInstance3D = MeshInstance3D.new()
		wave.name = "Wave%d" % index
		wave.mesh = hoop
		wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wave.visible = false
		add_child(wave)
		_waves.append(wave)


## The whole copy at once, for whoever only wants to see the effect.
func play(intensity: float = 1.0) -> void:
	set_progress(intensity)


func stop() -> void:
	set_progress(0.0)


func set_progress(done: float) -> void:
	if done == _done:
		return
	_done = clampf(done, 0.0, 1.0)
	_shards.emitting = _done > 0.0
	_shards.amount_ratio = lerpf(0.5, 1.0, _done)
	set_process(_done > 0.0)
	for wave: MeshInstance3D in _waves:
		wave.visible = _done > 0.0
	if _done == 0.0:
		_climb = 0.0


func _process(delta: float) -> void:
	_shards.rotate_y(lerpf(1.5, 6.0, _done) * delta)
	_climb += lerpf(tuning.altar_wave_hz.x, tuning.altar_wave_hz.y, _done) * delta
	for index: int in _waves.size():
		# One after the other: a wave only starts once its turn has come.
		var way: float = _climb / _waves.size() - float(index) / _waves.size()
		_waves[index].visible = way > 0.0
		var up: float = fposmod(way, 1.0)
		_waves[index].position.y = lerpf(FLOOR_M, CRYSTAL_M, up)
		_waves[index].scale = Vector3.ONE * lerpf(WIDE_M, NARROW_M, ease(up, 0.6))
