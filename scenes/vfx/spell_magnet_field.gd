class_name SpellMagnetField
extends VfxEffect
## The pull of Ímã Caótico: a toy magnet pops up over the caster and shakes, rings close in
## on them from as far as it reaches, and a stream of beads comes ahead of each thing that
## it pulls, wherever that thing is by then.
##
## Tree: SpellMagnetField (Node3D at the caster's feet)
##       '- Rings, Beads, Magnet (VfxSwarm)

const RINGS: int = 3
## How much later than the one before each ring leaves, as a share of the whole.
const RING_LAG: float = 0.2
const RING_END_M: float = 0.6
const MOST_THINGS: int = 16
const PER_STREAM: int = 7
const BEAD_M: float = 0.09
const LOOPS: float = 3.0
const CHEST: Vector3 = Vector3(0.0, 0.9, 0.0)
const MAGNET_AT: Vector3 = Vector3(0.0, 2.65, 0.0)
## The bend of the horseshoe, then two pieces for each leg, the last one its pale tip.
const BEND: int = 9
const PIECES: int = BEND + 4
const BEND_M: float = 0.27
const PIECE_M: Vector3 = Vector3(0.17, 0.15, 0.17)
const LEG_M: float = 0.16
const POP: float = 0.16

var _rings: VfxSwarm
var _beads: VfxSwarm
var _magnet: VfxSwarm
var _things: Array[PhysicsBody3D] = []
var _reach_m: float = 0.0
var _run: Tween = null


func _build() -> void:
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.96
	torus.outer_radius = 1.0
	torus.rings = 48
	torus.ring_segments = 6
	_rings = _add_swarm(&"Rings", VfxSwarm.new(torus, RINGS))
	_beads = _add_swarm(&"Beads", VfxSwarm.of_beads(MOST_THINGS * PER_STREAM))
	_magnet = _add_swarm(&"Magnet", VfxSwarm.new(BoxMesh.new(), PIECES))
	visible = false


func _add_swarm(swarm_name: StringName, swarm: VfxSwarm) -> VfxSwarm:
	swarm.name = swarm_name
	add_child(swarm)
	return swarm


func pull_in(things: Array[PhysicsBody3D], reach_m: float) -> void:
	_things = things.slice(0, MOST_THINGS)
	_beads.multimesh.visible_instance_count = _things.size() * PER_STREAM
	_reach_m = reach_m
	play()


func play(_intensity: float = 1.0) -> void:
	visible = true
	if _run != null:
		_run.kill()
	_run = create_tween()
	_run.tween_method(_show_at, 0.0, 1.0, tuning.magnet_sec)
	_finish_after(tuning.magnet_sec + 0.05)


func is_playing() -> bool:
	return _run != null and _run.is_running()


func _show_at(share: float) -> void:
	for index: int in RINGS:
		var own: float = clampf((share - index * RING_LAG) / (1.0 - RING_LAG * (RINGS - 1)), 0.0, 1.0)
		var radius: float = lerpf(_reach_m, RING_END_M, ease(own, 1.6))
		_rings.place(index, Transform3D(Basis.from_scale(Vector3(radius, 1.0, radius)),
				Vector3.UP * 0.12), _faded(tuning.spell_color, sin(own * PI)))
	for index: int in _things.size():
		_stream(index, share)
	_show_magnet(share)


## The beads run from the thing to the caster along an arch, over and over.
func _stream(thing: int, share: float) -> void:
	var from: Vector3 = _things[thing].global_position - global_position - CHEST
	var arch: Vector3 = Vector3.UP * minf(from.length() * 0.18, 1.2)
	for place: int in PER_STREAM:
		var own: float = fposmod(share * LOOPS + float(place) / PER_STREAM, 1.0)
		var size: float = BEAD_M * sin(own * PI) * (1.0 - share)
		_beads.place(thing * PER_STREAM + place, Transform3D(Basis.from_scale(Vector3.ONE * size),
				CHEST + from * (1.0 - own) + arch * sin(own * PI)),
				_faded(tuning.spell_back_color if thing % 2 == 1 else tuning.spell_color, 1.0))


## A horseshoe with its tips down, turned to whoever looks.
func _show_magnet(share: float) -> void:
	var size: float = (ease(minf(share / POP, 1.0), 0.3) * minf((1.0 - share) / POP, 1.0)
			* (1.0 + 0.07 * sin(share * 40.0)))
	var camera: Camera3D = get_viewport().get_camera_3d()
	var turn: float = camera.global_rotation.y if camera != null else 0.0
	var shake: float = sin(share * 60.0) * 0.12 * (1.0 - share)
	var whole: Transform3D = Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.BACK, shake)
			* Basis.from_scale(Vector3.ONE * maxf(size, 0.001)), MAGNET_AT)
	for index: int in PIECES:
		var piece: Transform3D
		var color: Color = tuning.magnet_color
		if index < BEND:
			var angle: float = PI * index / (BEND - 1)
			piece = Transform3D(Basis(Vector3.BACK, angle), Vector3(cos(angle), sin(angle), 0.0) * BEND_M)
		else:
			var leg: int = index - BEND
			piece.origin = Vector3(BEND_M * (1.0 if leg % 2 == 0 else -1.0), -LEG_M * (leg / 2 + 0.75), 0.0)
			if leg >= 2:
				color = tuning.magnet_tip_color
		piece.basis = piece.basis.scaled_local(PIECE_M if index < BEND else Vector3(PIECE_M.x, LEG_M, PIECE_M.z))
		_magnet.place(index, whole * piece, color)


func _faded(color: Color, alpha: float) -> Color:
	return Color(color * tuning.spell_energy, color.a * alpha)
