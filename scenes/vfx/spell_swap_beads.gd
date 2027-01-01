class_name SpellSwapBeads
extends VfxEffect
## Troca de Lugar: both strings of beads twist past each other twice.
##
## Tree: SpellSwapBeads (Node3D at one of the two places)
##       '- Beads (VfxSwarm)

const PER_STREAM: int = 22
const TRAIL: float = 0.62
const ARCH_SHARE: float = 0.22
const ARCH_MAX_M: float = 1.8
const BEAD_M: float = 0.13

var _beads: VfxSwarm
var _count: int
var _way: Vector3 = Vector3.ZERO
var _run: Tween = null


func _build() -> void:
	_count = tuning.scaled_amount(PER_STREAM * 2) / 2
	_beads = VfxSwarm.of_beads(_count * 2)
	_beads.name = &"Beads"
	add_child(_beads)
	visible = false


func cross_to(other: Vector3) -> void:
	_way = other - global_position
	play()


func play(_intensity: float = 1.0) -> void:
	visible = true
	if _run != null:
		_run.kill()
	_run = create_tween()
	_run.tween_method(_show_at, 0.0, 1.0 + TRAIL, tuning.swap_sec)
	_finish_after(tuning.swap_sec + 0.05)


func is_playing() -> bool:
	return _run != null and _run.is_running()


func _show_at(head: float) -> void:
	var side: Vector3 = _way.cross(Vector3.UP).normalized()
	var height: float = minf(_way.length() * ARCH_SHARE, ARCH_MAX_M)
	for index: int in _count * 2:
		var tail: float = float(index % _count) / _count
		var back: bool = index >= _count
		var own: float = clampf(head - tail * TRAIL, 0.0, 1.0)
		var part: float = 1.0 - own if back else own
		var size: float = BEAD_M * (1.0 - 0.8 * tail) * smoothstep(0.0, 0.1, minf(own, 1.0 - own))
		var bow: Vector3 = Vector3.UP * (0.32 * sin(part * PI) + 0.58 * sin(part * TAU))
		bow += side * 0.42 * sin(part * PI)
		var color: Color = tuning.spell_back_color if back else tuning.spell_color
		var center: Vector3 = _way * part + bow * height * (-1.0 if back else 1.0)
		_beads.place(index, Transform3D(Basis.from_scale(Vector3.ONE * size), center),
				Color(color * tuning.spell_energy, color.a))
