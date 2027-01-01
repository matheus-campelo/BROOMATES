class_name SpellFloatAura
extends VfxEffect
## Levitação Instável on whoever has it: a wobbling spring underfoot that closes
## as time runs out, shedding rising sparks.
##
## Tree: any wizard > SpellFloatAura (Node3D at the feet)
##       '- Ring, Motes (VfxSwarm)

const RADIUS_START: float = 0.75
const RADIUS_END: float = 0.25
const BOB_M: float = 0.05
const TURNS_PER_S: float = 0.8
## The ring leans, so that one can see it turn.
const LEAN: float = 0.23
const MOTES: int = 12
const MOTE_M: float = 0.064
const MOTE_RISE_M: float = 1.9
const MOTE_RISE_S: float = 1.2

var _ring: VfxSwarm
var _motes: VfxSwarm
var _whole_s: float = 1.0
var _left_s: float = 0.0


func _build() -> void:
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.88
	torus.outer_radius = 1.0
	torus.rings = 40
	torus.ring_segments = 10
	_ring = VfxSwarm.new(torus, 3)
	_ring.name = &"Ring"
	add_child(_ring)
	_motes = VfxSwarm.of_beads(tuning.scaled_amount(MOTES))
	_motes.name = &"Motes"
	add_child(_motes)
	visible = false


## Here the intensity is how many seconds it lasts, as with TumbleStars.
func play(seconds: float = 1.0) -> void:
	_whole_s = maxf(seconds, 0.1)
	_left_s = _whole_s
	visible = true
	set_process(true)


func stop() -> void:
	super()
	_left_s = 0.0
	visible = false
	set_process(false)


func is_playing() -> bool:
	return _left_s > 0.0


func _process(delta: float) -> void:
	_left_s -= delta
	if _left_s <= 0.0:
		stop()
		_notify_finished()
		return
	var color: Color = Color(tuning.lift_color * tuning.spell_energy, tuning.lift_color.a)
	var turn: float = _left_s * TAU * TURNS_PER_S
	var radius: float = lerpf(RADIUS_END, RADIUS_START, _left_s / _whole_s)
	for tier: int in _ring.multimesh.instance_count:
		var phase: float = turn + tier * PI * 0.65
		var span: float = radius * (1.0 - tier * 0.23)
		var tilt: Basis = Basis(Vector3.UP, phase) * Basis(Vector3.RIGHT, LEAN)
		var height: float = 0.03 - tier * 0.14 + BOB_M * sin(phase)
		_ring.place(tier, Transform3D(tilt.scaled_local(Vector3(span, 0.6, span)),
				Vector3.UP * height), color if tier != 1 else tuning.spell_color)
	var count: int = _motes.multimesh.instance_count
	for index: int in count:
		var up: float = fposmod(float(index) / count - _left_s / MOTE_RISE_S, 1.0)
		# The golden angle spreads them evenly without a pattern.
		var out: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, index * 2.4 + turn * 0.25)
		_motes.place(index, Transform3D(Basis.from_scale(Vector3(0.7, 1.8, 0.7)
				* MOTE_M * sin(up * PI)),
				out * lerpf(0.45, 0.65, up) + Vector3.UP * MOTE_RISE_M * up), color)
