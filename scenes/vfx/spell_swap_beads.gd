class_name SpellSwapBeads
extends VfxEffect
## The trade of Troca de Lugar: two streams of beads, one for each of the two, that cross
## in the air on the way to the other's place.
##
## Tree: SpellSwapBeads (Node3D at one of the two places)
##       '- Beads (VfxSwarm)

const PER_STREAM: int = 18
## How far behind the one before each bead flies, as a share of the way.
const GAP: float = 0.03
const ARCH_SHARE: float = 0.22
const ARCH_MAX_M: float = 1.8
const BEAD_M: float = 0.11

var _beads: VfxSwarm
var _way: Vector3 = Vector3.ZERO
var _run: Tween = null


func _build() -> void:
	_beads = VfxSwarm.of_beads(PER_STREAM * 2)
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
	_run.tween_method(_show_at, 0.0, 1.0 + GAP * PER_STREAM, tuning.swap_sec)
	_finish_after(tuning.swap_sec + 0.05)


func is_playing() -> bool:
	return _run != null and _run.is_running()


func _show_at(head: float) -> void:
	var side: Vector3 = _way.cross(Vector3.UP).normalized()
	var arch: Vector3 = (Vector3.UP + side) * minf(_way.length() * ARCH_SHARE, ARCH_MAX_M)
	for index: int in PER_STREAM * 2:
		var place: int = index % PER_STREAM
		var is_back: bool = index >= PER_STREAM
		var own: float = head - place * GAP
		var size: float = BEAD_M * (1.0 - float(place) / PER_STREAM)
		if own <= 0.0 or own >= 1.0:
			size = 0.0
		var bow: Vector3 = arch * sin(clampf(own, 0.0, 1.0) * PI)
		if is_back:
			bow -= side * 2.0 * bow.dot(side)
		var color: Color = tuning.spell_back_color if is_back else tuning.spell_color
		_beads.place(index, Transform3D(Basis.from_scale(Vector3.ONE * size),
				_way * (1.0 - own if is_back else own) + bow),
				Color(color * tuning.spell_energy, color.a))
