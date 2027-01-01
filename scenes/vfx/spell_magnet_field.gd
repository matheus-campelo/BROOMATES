class_name SpellMagnetField
extends VfxEffect
## The pull of Ímã Caótico: a toy magnet pops up over the caster and shakes, rings close in
## on them from as far as it reaches, and the metal spins off filings.
##
## Tree: SpellMagnetField (Node3D at the caster's feet)
##       '- Rings, Beads, Magnet (VfxSwarm)

const RINGS: int = 3
## How much later than the one before each ring leaves, as a share of the whole.
const RING_LAG: float = 0.2
const RING_END_M: float = 0.6
const MOST_THINGS: int = 16
const FILINGS: int = 32
const FILING_M: Vector3 = Vector3(0.055, 0.06, 0.16)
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
var _per_stream: int
var _reach_m: float = 0.0
var _run: Tween = null


func _build() -> void:
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.96
	torus.outer_radius = 1.0
	torus.rings = 48
	torus.ring_segments = 6
	_rings = _add_swarm(&"Rings", VfxSwarm.new(torus, RINGS))
	_beads = _add_swarm(&"Beads", VfxSwarm.of_beads(tuning.scaled_amount(FILINGS)))
	_magnet = _add_swarm(&"Magnet", VfxSwarm.new(BoxMesh.new(), PIECES))
	visible = false


func _add_swarm(swarm_name: StringName, swarm: VfxSwarm) -> VfxSwarm:
	swarm.name = swarm_name
	add_child(swarm)
	return swarm


func pull_in(things: Array[PhysicsBody3D], reach_m: float) -> void:
	var count: int = _beads.multimesh.instance_count
	_things = things.slice(0, mini(count, MOST_THINGS))
	_per_stream = mini(10, count / maxi(1, _things.size()))
	_beads.multimesh.visible_instance_count = _things.size() * _per_stream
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
				Vector3.UP * 0.12), _faded(tuning.magnet_color, sin(own * PI)))
	for index: int in _things.size():
		_stream(index, share)
	_show_magnet(share)


## Only the filings spiral. The hit still travels in a straight line.
func _stream(thing: int, share: float) -> void:
	var body: PhysicsBody3D = _things[thing]
	var live: bool = is_instance_valid(body) and body.is_inside_tree()
	var from: Vector3 = body.global_position - global_position - CHEST if live else Vector3.ZERO
	var axis: Vector3 = from.normalized() if from.length() > 0.01 else Vector3.BACK
	var frame: Basis = Basis.looking_at(axis, Vector3.RIGHT if absf(axis.y) > 0.99 else Vector3.UP)
	for place: int in _per_stream:
		var own: float = fposmod(share * LOOPS + float(place) / _per_stream, 1.0)
		var phase: float = TAU * (own + share + thing * 0.5)
		var arc: Vector3 = frame.x * cos(phase) + frame.y * sin(phase)
		var size: float = sin(own * PI) * (1.0 - share) if live else 0.0
		var center: Vector3 = CHEST + from * (1.0 - own) + arc * 0.55 * size
		_beads.place(thing * _per_stream + place, Transform3D(frame.scaled_local(FILING_M * size), center),
				_faded(tuning.magnet_tip_color if place % 2 == 1 else tuning.magnet_color, 1.0))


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
