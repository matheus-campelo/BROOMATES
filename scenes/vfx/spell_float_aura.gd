class_name SpellFloatAura
extends VfxEffect
## Levitação Instável on whoever has it: a ring under the feet that closes as the time
## runs out, and motes that rise around the body.
##
## Tree: any wizard > SpellFloatAura (Node3D at the feet)
##       '- Ring, Motes (VfxSwarm)

const RADIUS_START: float = 0.75
const RADIUS_END: float = 0.25
const BOB_M: float = 0.05
const TURNS_PER_S: float = 0.8
## The ring leans, so that one can see it turn.
const LEAN: float = 0.14
const MOTES: int = 12
const MOTE_M: float = 0.05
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
	_ring = VfxSwarm.new(torus, 1)
	_ring.name = &"Ring"
	add_child(_ring)
	_motes = VfxSwarm.of_beads(MOTES)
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
	var color: Color = Color(tuning.spell_color * tuning.spell_energy, tuning.spell_color.a)
	var turn: float = _left_s * TAU * TURNS_PER_S
	var radius: float = lerpf(RADIUS_END, RADIUS_START, _left_s / _whole_s)
	_ring.place(0, Transform3D(Basis(Vector3.UP, turn)
			* Basis(Vector3.RIGHT, LEAN) * Basis.from_scale(Vector3(radius, 0.7, radius)),
			Vector3.UP * (0.02 + BOB_M * sin(turn * 0.5))), color)
	for index: int in MOTES:
		var up: float = fposmod(float(index) / MOTES - _left_s / MOTE_RISE_S, 1.0)
		# The golden angle spreads them evenly without a pattern.
		var out: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, index * 2.4 + turn * 0.25)
		_motes.place(index, Transform3D(Basis.from_scale(Vector3.ONE * MOTE_M * sin(up * PI)),
				out * lerpf(0.45, 0.65, up) + Vector3.UP * MOTE_RISE_M * up), color)
