class_name SpellPushWave
extends VfxEffect
## The shove of Empurrão Telecinético: rings that race away from the caster and open up,
## with streaks between them.
##
## Tree: SpellPushWave (Node3D at the caster's chest, -Z along the aim)
##       '- Rings, Streaks (VfxSwarm)

const RINGS: int = 3
const STREAKS: int = 14
## How much later than the one before each ring leaves, as a share of the whole.
const RING_LAG: float = 0.16
const START_M: float = 0.7
const RADIUS_START: float = 0.35
const RADIUS_END: float = 2.3
## Turns the flat torus to face the way it flies.
const FACING: Basis = Basis(Vector3(1.0, 0.0, 0.0), Vector3(0.0, 0.0, 1.0),
		Vector3(0.0, -1.0, 0.0))

var _rings: VfxSwarm
var _streaks: VfxSwarm
var _reach_m: float = 0.0
var _run: Tween = null


func _build() -> void:
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.91
	torus.outer_radius = 1.0
	torus.rings = 48
	torus.ring_segments = 8
	_rings = VfxSwarm.new(torus, RINGS)
	_rings.name = &"Rings"
	add_child(_rings)
	var streak: CapsuleMesh = CapsuleMesh.new()
	streak.radius = 0.035
	streak.height = 0.9
	streak.radial_segments = 6
	streak.rings = 2
	_streaks = VfxSwarm.new(streak, tuning.scaled_amount(STREAKS))
	_streaks.name = &"Streaks"
	add_child(_streaks)
	visible = false


func sweep(aim: Vector3, reach_m: float) -> void:
	_reach_m = reach_m
	var way: Vector3 = aim.normalized()
	basis = Basis.looking_at(way, Vector3.RIGHT if absf(way.y) > 0.99 else Vector3.UP)
	play()


func play(_intensity: float = 1.0) -> void:
	visible = true
	if _run != null:
		_run.kill()
	_run = create_tween()
	_run.tween_method(_show_at, 0.0, 1.0, tuning.push_sec)
	_finish_after(tuning.push_sec + 0.05)


func is_playing() -> bool:
	return _run != null and _run.is_running()


func _show_at(share: float) -> void:
	for index: int in RINGS:
		var late: float = index * RING_LAG
		var own: float = clampf((share - late) / (1.0 - RING_LAG * (RINGS - 1)), 0.0, 1.0)
		var out: float = ease(own, 0.55)
		var radius: float = lerpf(RADIUS_START, RADIUS_END, out)
		_rings.place(index, Transform3D(
				Basis.from_scale(Vector3(radius, radius, 1.0)) * FACING,
				Vector3.FORWARD * lerpf(START_M, _reach_m, out)),
				_faded(1.0 - smoothstep(0.35, 1.0, own) if own > 0.0 else 0.0))
	var count: int = _streaks.multimesh.instance_count
	for index: int in count:
		# The golden angle spreads them evenly without a pattern.
		var turn: float = index * 2.4
		var out: float = ease(share, 0.8 + 0.06 * (index % 5))
		var off: Vector3 = Vector3(cos(turn), sin(turn), 0.0) * (0.3 + 0.7 * sqrt(
				(index + 0.5) / count)) * lerpf(RADIUS_START, RADIUS_END, out)
		var streak: Basis = FACING.scaled_local(Vector3(1.0, 1.9 * sin(share * PI), 1.0))
		var color: Color = Color.WHITE.lerp(_faded(1.0), share)
		_streaks.place(index, Transform3D(streak, off + Vector3.FORWARD * lerpf(START_M, _reach_m, out)),
				Color(color, 1.0 - share * share))


func _faded(alpha: float) -> Color:
	return Color(tuning.push_color * tuning.spell_energy, tuning.push_color.a * alpha)
