class_name WizardLocomotion
extends RefCounted
## Locomocao a pe do mago (extraido de wizard_player.gd pelo teto de
## linhas): andar/correr/agachar/pular/borda baixa com as MESMAS regras
## p/ P1 e P2 (snapshot do PlayerInput, base da camera compartilhada,
## peso nas maos, estamina). O mago dono do estado chama process_active
## no tick; tombo por queda volta como pedido via trigger_tumble.

const SHARED_TURN: float = 0.3
## Whoever helps carry catches up with the one who leads, who walks as fast otherwise.
const HELPER_SPEED: float = 1.2
## A jump on level ground lands just above it, so only a longer fall shakes the camera.
const KNEES_TAKE_MPS: float = 6.0

var _wizard: WizardPlayer = null
var _input: PlayerInput = null
var _posture: WizardPosture = null
var _stamina: WizardStamina = null
var _hands: PlayerHands = null
var _camera_rig: ThirdPersonCamera = null
var _visual_root: WizardVisual = null
var _ledge_low_ray: RayCast3D = null
var _ledge_high_ray: RayCast3D = null
var _last_air_vy: float = 0.0
var _ledge_cooldown: float = 0.0


func setup(wizard: WizardPlayer, input: PlayerInput,
		posture: WizardPosture, stamina: WizardStamina,
		hands: PlayerHands, camera_rig: ThirdPersonCamera,
		visual_root: WizardVisual, ledge_low_ray: RayCast3D,
		ledge_high_ray: RayCast3D) -> void:
	_wizard = wizard
	_input = input
	_posture = posture
	_stamina = stamina
	_hands = hands
	_camera_rig = camera_rig
	_visual_root = visual_root
	_ledge_low_ray = ledge_low_ray
	_ledge_high_ray = ledge_high_ray


func process_active(delta: float) -> void:
	if _ledge_cooldown > 0.0:
		_ledge_cooldown = maxf(0.0, _ledge_cooldown - delta)
	var was_on_floor: bool = _wizard.is_on_floor()
	var move_dir: Vector3 = _get_move_direction()
	var hold_weight: PlayerHands.HoldWeight = _hands.get_burden()
	_posture.update(delta, _input.crouch_held)
	var speed: float = _wizard.walk_speed
	var jump_mult: float = 1.0
	var allow_sprint: bool = not _posture.is_crouching() \
		and hold_weight != PlayerHands.HoldWeight.HEAVY
	if hold_weight == PlayerHands.HoldWeight.HEAVY:
		speed *= 0.72
		jump_mult = 0.70
	# Sprint pede stick quase no topo; meio stick anda proporcional.
	var wants_sprint: bool = allow_sprint and move_dir.length() > 0.55 \
		and _input.sprint_held
	var sprinting: bool = _stamina.update(delta, wants_sprint)
	if _wizard.owns_presentation:
		_camera_rig.set_mode(ThirdPersonCamera.Mode.SPRINT if sprinting
			else ThirdPersonCamera.Mode.EXPLORE)
	if sprinting:
		speed = _wizard.sprint_speed \
			* (0.88 if hold_weight == PlayerHands.HoldWeight.LIGHT else 1.0)
	elif _posture.is_crouching():
		speed = _wizard.crouch_speed
	if _hands.is_helping():
		speed *= HELPER_SPEED
	var is_pushed: bool = _wizard.air.is_pushed()
	var accel_t: float = clampf(_wizard.air.grip(was_on_floor) * delta, 0.0, 1.0)
	_wizard.velocity.x = lerpf(_wizard.velocity.x, move_dir.x * speed, accel_t)
	_wizard.velocity.z = lerpf(_wizard.velocity.z, move_dir.z * speed, accel_t)
	_wizard.velocity = _wizard.air.pushed(_wizard.velocity, was_on_floor, delta)
	# Coyote+buffer no PlayerInput: pulo vale no chao ou logo apos a borda.
	if _try_ledge_climb(move_dir):
		_input.try_consume_jump()  # descarta o buffer: escalada ja e o pulo
	elif _input.try_consume_jump():
		_wizard.velocity.y = _wizard.jump_velocity * jump_mult
	elif not _wizard.is_on_floor():
		_wizard.velocity = _wizard.air.fall(_wizard.velocity, _wizard.gravity, delta)
		_last_air_vy = _wizard.velocity.y
	_wizard.move_and_slide()
	if not was_on_floor and _wizard.is_on_floor():
		var impact_speed: float = -_last_air_vy
		_last_air_vy = 0.0
		if _wizard.owns_presentation:
			_camera_rig.add_shake(CameraJuice.DEFAULT_TUNING.trauma_of(impact_speed - KNEES_TAKE_MPS))
		if impact_speed >= _wizard.fall_tumble_speed:
			_wizard.trigger_tumble(
				Vector3(_wizard.velocity.x, 0.0, _wizard.velocity.z) * 0.5,
				_wizard.default_tumble_duration, false)
			return
	elif _wizard.is_on_floor():
		_last_air_vy = 0.0
	_turn(delta, move_dir if sprinting else _keep_looking(move_dir), is_pushed)


## Whoever already has a mannequin in sight and keeps the camera on it walks without taking
## their eyes off it, backwards too (GDD 5.1). The camera alone never does: the head has to be
## on it first, and it is the head that freezes it.
func _keep_looking(move_dir: Vector3) -> Vector3:
	if move_dir.is_zero_approx():
		return move_dir
	for mannequin: CharacterBody3D in _wizard.get_tree().get_nodes_in_group(HeadSight.MANNEQUINS):
		var way: Vector3 = mannequin.global_position - _wizard.global_position
		if (HeadSight.is_ahead(_rig_of_view().get_forward_flat(), way)
				and HeadSight.sees(_wizard, mannequin)):
			return way * Vector3(1.0, 0.0, 1.0)
	return move_dir


## Towards where the wizard goes, or towards the end of the load that they help with.
## Reading, the back stays to the camera, which looks at the page over the shoulder, and
## pushed about, to where they come from.
## A load on two pairs of hands swings slowly, or the helper would lose hold of it.
func _turn(delta: float, move_dir: Vector3, is_pushed: bool) -> void:
	var facing: Vector3 = move_dir
	if _hands.raised.is_up() or is_pushed:
		facing = _camera_rig.get_forward_flat()
	elif _hands.is_helping():
		facing = _hands.get_helped_body().global_position - _wizard.global_position
		facing.y = 0.0
	if facing.length_squared() <= 0.01:
		return
	var turn_speed: float = _wizard.turn_speed * (SHARED_TURN if _hands.is_shared() else 1.0)
	_visual_root.rotation.y = lerp_angle(_visual_root.rotation.y,
		atan2(-facing.x, -facing.z), clampf(turn_speed * delta, 0.0, 1.0))


## Direcao na base da camera (compartilhada no P2) COM magnitude
## analogica: meio stick = meia velocidade, teclado magnitude 1.
func _get_move_direction() -> Vector3:
	var input_vec: Vector2 = _input.move_vector
	if input_vec.length_squared() < 0.0001:
		return Vector3.ZERO
	var forward: Vector3 = _rig_of_view().get_forward_flat()
	var right: Vector3 = forward.cross(Vector3.UP).normalized()
	return right * input_vec.x + forward * (-input_vec.y)


## The camera that this player looks through.
func _rig_of_view() -> ThirdPersonCamera:
	var reference: WizardPlayer = _wizard.get_movement_reference()
	if reference != null:
		var ref_rig: ThirdPersonCamera = reference.get_node_or_null(
			^"CameraRig") as ThirdPersonCamera
		if ref_rig != null:
			return ref_rig
	return _camera_rig


func _try_ledge_climb(move_dir: Vector3) -> bool:
	if _ledge_cooldown > 0.0 or _posture.is_crouching():
		return false
	if move_dir.length_squared() < 0.01:
		return false
	if _ledge_low_ray.is_colliding() and not _ledge_high_ray.is_colliding() \
			and _input.jump_held:
		var dir: Vector3 = move_dir.normalized()
		_wizard.velocity = Vector3(dir.x * _wizard.walk_speed,
			_wizard.ledge_climb_up_velocity, dir.z * _wizard.walk_speed)
		_ledge_cooldown = 0.35
		return true
	return false
