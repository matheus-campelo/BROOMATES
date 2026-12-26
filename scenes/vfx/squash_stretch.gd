class_name SquashStretch
extends Node
## Cartoon squash and stretch of the wizard's jump, landing and steps: a damped spring on the
## height of the model, with the width that keeps its volume. The feet stay put, for the
## origin of the model is on the floor. The model has no collision shape and no ray under
## it, which would change size too: VisualRoot, its parent, has the rays of the ledge climb.
##
## Tree: VisualRoot (WizardVisual)
##       |- WizardModel (Node3D, the one that changes size)
##       '- SquashStretch (Node)

## Back to its own height in 0.15 s, past it by a quarter as much, and at rest in 0.35 s.
const STIFFNESS: float = 530.0
const DAMPING: float = 18.4
## The speed that makes this spring move by 1 at the most.
const KICK: float = 38.0
## A frame longer than this would make the spring gain strength instead of losing it.
const MAX_STEP_S: float = 0.033
## The bounce of the steps comes and goes in this time.
const BOUNCE_FADE_S: float = 0.15

var _model: Node3D
var _animator: WizardAnimator
var _step_bounce: float
var _bounce: float = 0.0
var _beat: float = 0.0
var _height: float = 0.0
var _speed: float = 0.0


func _init(model: Node3D, animator: WizardAnimator) -> void:
	name = "SquashStretch"
	_model = model
	_animator = animator
	var life: WizardLifeData = load(WizardLifeRig.LIFE_DATA_PATH) as WizardLifeData
	_step_bounce = life.step_bounce
	animator.jumped.connect(func() -> void: kick(life.jump_stretch))
	animator.landed.connect(func(impact: float) -> void:
		kick(-minf(impact * life.land_squash_per_mps, life.land_squash_max)))


## 0.1 stretches it by up to 10 %, and -0.1 squashes it as much.
func kick(amount: float) -> void:
	_speed += amount * KICK


func _process(delta: float) -> void:
	var step: float = minf(delta, MAX_STEP_S)
	_speed -= (STIFFNESS * _height + DAMPING * _speed) * step
	_height += _speed * step
	var phase: float = _animator.gait_phase()
	_bounce = move_toward(_bounce, 0.0 if phase < 0.0 else _step_bounce, _step_bounce * step / BOUNCE_FADE_S)
	if phase >= 0.0:
		_beat = cos(2.0 * phase)  # tall over the one foot that carries him, short when both are down
	var height: float = 1.0 + _height + _bounce * _beat
	var width: float = 1.0 / sqrt(height)
	_model.scale = Vector3(width, height, width)
