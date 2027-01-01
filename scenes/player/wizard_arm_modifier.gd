class_name WizardArmModifier
extends SkeletonModifier3D
## Camada aditiva de vida dos bracos: cotovelo flexionado pulsante EM
## FASE com o passo, lag/follow-through por springs, maos com atraso
## extra, firmeza+tremor+bob ao carregar, braco livre compensando,
## vivo no ar, contido sentado, solto no tombo. A simulacao vive em
## WizardArmSolver; aqui so o vinculo com o esqueleto: indices/eixos
## dos ossos e aplicacao aditiva das rotacoes (graus -> quaternion).
## RELOGIO: get_process_delta_time clampado, igual aos irmaos (sem
## relogio de parede).

const BONE_NAMES: Array[String] = ["upper_arm_r", "forearm_r", "hand_r",
		"upper_arm_l", "forearm_l", "hand_l"]
const WALK_MIN_SPEED: float = WizardArmSolver.WALK_MIN_SPEED

var _skeleton: Skeleton3D = null
var _bone_idx: Array[int] = []
var _axes: Array[Vector3] = []  # 3 por osso, eixos do modelo no local
var _out_deg: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO,
		Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _solver: WizardArmSolver = WizardArmSolver.new()
## Espelhos do solver p/ diagnostico/testes (mesmos objetos).
var _arms: Array[WizardArmSolver.ArmState] = _solver.arms
var _phase: float:
	get:
		return _solver.phase
	set(value):
		_solver.phase = value


func setup(skeleton: Skeleton3D, data: WizardLifeData,
		phase_offset: float) -> void:
	_skeleton = skeleton if skeleton != null else get_skeleton()
	_solver.setup(data, phase_offset)
	_arms = _solver.arms
	_bone_idx.clear()
	_axes.clear()
	if _skeleton == null:
		return
	for bone_name: String in BONE_NAMES:
		var idx: int = _skeleton.find_bone(bone_name)
		_bone_idx.append(idx)
		if idx < 0:
			_axes.append_array([Vector3.RIGHT, Vector3.UP, Vector3.BACK])
			continue
		var inv: Basis = _skeleton.get_bone_global_rest(idx).basis.inverse()
		for axis: Vector3 in [Vector3.RIGHT, Vector3.UP, Vector3.BACK]:
			_axes.append((inv * axis).normalized())


## Respawn/teleporte/setup duplo: springs, fase e derivados zerados.
func reset() -> void:
	_solver.reset()
	_arms = _solver.arms


## The arms come down with an item that is held lower than usual.
func reach(over_m: float) -> void:
	_solver.reach_m = over_m


## `gait_phase` >= 0: fase real do clip (rad). `crouching` so alimenta
## o fallback de frequencia quando nao ha animator. `delta`: tempo desde o
## feed anterior.
func feed_motion(delta: float, velocity: Vector3, yaw_rate: float, speed: float,
		grounded: bool, hold_weight: int, seated: bool, tumbled: bool,
		gait_phase: float = -1.0, crouching: bool = false) -> void:
	_solver.feed_motion(delta, _skeleton, velocity, yaw_rate, speed, grounded,
			hold_weight, seated, tumbled, gait_phase, crouching)


func _process_modification() -> void:
	if _skeleton == null or _bone_idx.is_empty():
		return
	var delta: float = clampf(get_process_delta_time(), 0.0, 0.1)
	_step(delta if delta > 0.0 else 1.0 / 60.0)
	_apply()


func _step(delta: float) -> void:
	_out_deg = _solver.step(delta, influence)


func _apply() -> void:
	for i: int in BONE_NAMES.size():
		var idx: int = _bone_idx[i]
		var deg: Vector3 = _out_deg[i]
		if idx < 0 or deg.is_zero_approx():
			continue
		var delta_q: Quaternion = Quaternion(_axes[i * 3], deg_to_rad(deg.x)) \
				* Quaternion(_axes[i * 3 + 1], deg_to_rad(deg.y)) \
				* Quaternion(_axes[i * 3 + 2], deg_to_rad(deg.z))
		_skeleton.set_bone_pose_rotation(idx,
				_skeleton.get_bone_pose_rotation(idx) * delta_q)
