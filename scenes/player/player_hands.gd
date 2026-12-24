class_name PlayerHands
extends Node3D
## Maos fisicas do mago: agarrar, carregar, soltar, arremessar, recolher
## acessorios, guardar/tirar caixa do cesto (BroomCargo). Arvore:
## WizardPlayer > HandsController (este) > HoldPoint + GrabArea. Carry
## ancora no facing do corpo, nunca no yaw da camera; arremesso segue a
## mira. Item recebe o delta rigido do hold frame + amortecimento: <=0,15 m
## do alvo andando/girando. Alvo clampado contra parede; grab exige LOS.
## Executor de maos (Onda 3 arquitetura): sem leitura de Input — o
## InteractionArbiter decide o verbo a partir do snapshot e chama
## try_grab_or_release()/try_retrieve_cargo()/process_throw_input().
## Segurando perto da vassoura ancorada guarda no cesto, longe solta;
## livre, alvo de maos vs vassoura, o mais perto vence (try_grab).
enum HoldWeight { NONE, LIGHT, HEAVY }
const PLAYER_LAYER_BIT: int = 2
const BOARD_RANGE_M: float = 3.2
const CHEST_HEIGHT: float = 1.0
signal item_grabbed(body: RigidBody3D, weight_mode: int)
signal item_released(body: RigidBody3D)
signal cosmetic_reattached(slot: StringName)
signal throw_charge_changed(ratio: float, charging: bool)
signal interact_target_changed(has_target: bool)
@export var hold_distance_light: float = 1.05
@export var hold_distance_heavy: float = 1.25
@export var follow_rate_light: float = 20.0  # 1/s; maior = mais colado
@export var follow_rate_heavy: float = 12.0  # pesado segue mais devagar
@export var min_throw_speed_light: float = 5.5
@export var max_throw_speed_light: float = 14.5
@export var min_throw_speed_heavy: float = 3.5
@export var max_throw_speed_heavy: float = 9.0
@export var throw_charge_time: float = 0.85
@export var throw_carrier_inherit: float = 0.5
@export var drop_velocity_inherit: float = 0.85  # fracao da vel. do mago ao soltar
var _camera_rig: ThirdPersonCamera = null
var _facing_node: Node3D = null
var _seat: SeatController = null
var _can_reattach_cb: Callable = Callable()
var _collision: CarryCollision = CarryCollision.new()
var _held_body: RigidBody3D = null
var _held_weight: HoldWeight = HoldWeight.NONE
var _held_original_mask: int = 0
var _held_original_freeze_mode: RigidBody3D.FreezeMode = RigidBody3D.FREEZE_MODE_STATIC
var _follow: HeldItemFollow = HeldItemFollow.new()
var _targeting: GrabTargeting = GrabTargeting.new()
var _throw: PlayerThrow = PlayerThrow.new()
var _had_interact_target: bool = false
var _input_enabled: bool = true
@onready var _hold_point: Marker3D = $HoldPoint
@onready var _grab_area: Area3D = $GrabArea
func _ready() -> void:
	process_physics_priority = 2  # held transform apos arbitro (grab)

func setup(camera_rig: ThirdPersonCamera, can_reattach_slot: Callable) -> void:
	_camera_rig = camera_rig
	_can_reattach_cb = can_reattach_slot
	_facing_node = get_parent().get_node_or_null(^"VisualRoot") as Node3D
	_seat = get_parent().get_node_or_null(^"SeatController") as SeatController
	_collision.setup(get_parent() as CollisionObject3D)
	_follow.setup(_collision)
	_targeting.setup(self, _grab_area, _collision, can_reattach_slot)
func set_input_enabled(enabled: bool) -> void:
	_input_enabled = enabled
	if not enabled: _cancel_throw_charge()
func get_hold_weight() -> HoldWeight: return _held_weight
func is_holding() -> bool: return _held_body != null and is_instance_valid(_held_body)
func get_held_body() -> RigidBody3D: return _held_body if is_holding() else null

## Alvo real das maos (clampado); item->alvo e o criterio de "nas maos".
func get_hold_target_position() -> Vector3:
	return _follow.hold_target if is_holding() else _hold_point.global_position
func _physics_process(delta: float) -> void:
	if _facing_node != null and is_instance_valid(_facing_node):
		rotation.y = _facing_node.global_rotation.y
	elif _camera_rig != null:
		rotation.y = _camera_rig.get_yaw()
	if _held_body != null and not is_instance_valid(_held_body): _reset_held_state()
	_update_held_transform(delta)
	_update_interact_hint()

## Verbo de maos (o arbitro chama). True = maos consumiram o toque.
func try_grab_or_release() -> bool:
	if is_holding():
		# Perto da vassoura ancorada guarda no cesto (BroomCargo); longe
		# ou cesto cheio, solta normal. Vale p/ E do P1 e [,] do P2.
		var cargo: BroomCargo = BroomCargo.find_deposit_target(
			get_tree(), global_position)
		if cargo != null:
			var body: RigidBody3D = _held_body
			release_held(Vector3.ZERO)
			if cargo.deposit(body, global_position):
				return true
		release_held(_drop_velocity())
		return true
	var cosmetic: DetachedProp = _find_closest_cosmetic()
	var item: RigidBody3D = _find_closest_grabbable()
	var hands_dist: float = INF
	if cosmetic != null:
		hands_dist = minf(hands_dist, global_position.distance_to(cosmetic.global_position))
	if item != null:
		hands_dist = minf(hands_dist, global_position.distance_to(item.global_position))
	if hands_dist == INF or _boardable_broom_distance() < hands_dist:
		return false  # sem alvo, ou vassoura mais perto: embarque vence
	if cosmetic != null and (item == null or global_position.distance_to(
			cosmetic.global_position) <= global_position.distance_to(item.global_position)):
		cosmetic_reattached.emit(cosmetic.collect())
	else:
		grab_body(item)
	return true
## Tira a ultima caixa do cesto p/ as maos (F do P1, [,] do P2).
func try_retrieve_cargo() -> bool:
	if is_holding(): return false
	var cargo: BroomCargo = BroomCargo.find_retrieve_target(
		get_tree(), global_position)
	if cargo == null: return false
	var body: RigidBody3D = cargo.retrieve()
	if body == null: return false
	grab_body(body)
	return true

func grab_body(rb: RigidBody3D) -> void:
	if rb == null or not is_instance_valid(rb): return
	if is_holding(): release_held(_drop_velocity())
	_held_body = rb
	_held_original_mask = rb.collision_mask
	_held_original_freeze_mode = rb.freeze_mode
	_held_weight = HoldWeight.HEAVY if bool(rb.get_meta(&"heavy", false)) else HoldWeight.LIGHT
	_collision.set_held(rb)
	_follow.reset()
	_follow.hold_target = rb.global_position
	rb.linear_velocity = Vector3.ZERO
	rb.angular_velocity = Vector3.ZERO
	rb.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	rb.freeze = true
	rb.collision_mask = _held_original_mask & ~PLAYER_LAYER_BIT
	# Item nas maos nao empurra o mago (clamp traz a caixa p/ a capsula).
	var carrier: PhysicsBody3D = get_parent() as PhysicsBody3D
	if carrier != null: carrier.add_collision_exception_with(rb)
	item_grabbed.emit(rb, int(_held_weight))
func release_held(launch_velocity: Vector3) -> void:
	if _held_body == null: return
	var released: RigidBody3D = _held_body
	var original_mask: int = _held_original_mask
	var original_freeze: RigidBody3D.FreezeMode = _held_original_freeze_mode
	_reset_held_state()
	_cancel_throw_charge()
	if is_instance_valid(released):
		var carrier: PhysicsBody3D = get_parent() as PhysicsBody3D
		if carrier != null: carrier.remove_collision_exception_with(released)
		released.freeze = false
		released.freeze_mode = original_freeze
		released.collision_mask = original_mask
		released.linear_velocity = launch_velocity
		released.angular_velocity = Vector3.ZERO  # destino sem spin surpresa
		item_released.emit(released)
func force_drop() -> void:
	_cancel_throw_charge()
	release_held(_carrier_velocity() * 0.5)

## Velocidade de arremesso p/ carga 0..1: mira + arco + heranca parcial.
func get_throw_velocity(charge: float) -> Vector3:
	var carrier_flat: Vector3 = _carrier_velocity()
	carrier_flat.y = 0.0
	return _get_throw_direction() * _compute_throw_speed(clampf(charge, 0.0, 1.0)) \
		+ carrier_flat * throw_carrier_inherit
## Carga do arremesso alimentada pelo snapshot (arbitro chama todo
## tick a pe; sentado/tombado as maos estao desligadas e cancela).
func process_throw_input(delta: float, held: bool, edge: bool) -> void:
	if not _input_enabled:
		_cancel_throw_charge()
		return
	var result: PlayerThrow.Result = _throw.update(
		delta, is_holding(), held, edge, throw_charge_time)
	match result:
		PlayerThrow.Result.STARTED:
			throw_charge_changed.emit(0.0, true)
		PlayerThrow.Result.CHARGING:
			throw_charge_changed.emit(_throw.charge, true)
		PlayerThrow.Result.RELEASE:
			release_held(get_throw_velocity(_throw.charge))
		_:
			pass

func _compute_throw_speed(charge: float) -> float:
	if _held_weight == HoldWeight.HEAVY:
		return lerpf(min_throw_speed_heavy, max_throw_speed_heavy, charge)
	return lerpf(min_throw_speed_light, max_throw_speed_light, charge)
func _get_throw_direction() -> Vector3:
	var aim_forward: Vector3 = -global_basis.z
	if _camera_rig != null: aim_forward = -_camera_rig.get_aim_basis().z
	return (aim_forward + Vector3(0.0, 0.25, 0.0)).normalized()
func _carrier_velocity() -> Vector3:
	var carrier: CharacterBody3D = get_parent() as CharacterBody3D
	return carrier.velocity if carrier != null else Vector3.ZERO
func _drop_velocity() -> Vector3:
	return (_carrier_velocity() * drop_velocity_inherit).limit_length(10.0)
func _chest_position() -> Vector3:
	return global_position + Vector3(0.0, CHEST_HEIGHT, 0.0)
func _update_held_transform(delta: float) -> void:
	if not is_holding():
		return
	var heavy: bool = _held_weight == HoldWeight.HEAVY
	var dist: float = hold_distance_heavy if heavy else hold_distance_light
	var pitch_offset: float = 0.0
	if _camera_rig != null:
		pitch_offset = clampf(_camera_rig.get_pitch() * 0.45, -0.35, 0.35)
	var rate: float = follow_rate_heavy if heavy else follow_rate_light
	_follow.update(delta, _held_body, _hold_point, _chest_position(),
		dist, pitch_offset, CHEST_HEIGHT, rate)

func _boardable_broom_distance() -> float:
	if _seat != null and _seat.is_seated(): return INF
	var best: float = INF
	for node: Node in get_tree().get_nodes_in_group(&"broom"):
		var broom: Broom = node as Broom
		if broom == null or not broom.is_anchored():
			continue
		if _seat != null and broom.is_seat_occupied(_seat.preferred_seat_index):
			continue
		var dist: float = global_position.distance_to(broom.global_position)
		if dist <= BOARD_RANGE_M: best = minf(best, dist)
	return best

func _update_interact_hint() -> void:
	var has_target: bool = false
	if not is_holding():
		has_target = _find_closest_cosmetic() != null or _find_closest_grabbable() != null \
			or _boardable_broom_distance() != INF
	if has_target != _had_interact_target:
		_had_interact_target = has_target
		interact_target_changed.emit(has_target)
func _find_closest_cosmetic() -> DetachedProp:
	return _targeting.closest_cosmetic(_chest_position())

func _find_closest_grabbable() -> RigidBody3D:
	return _targeting.closest_grabbable(_chest_position())

func _cancel_throw_charge() -> void:
	if _throw.cancel():
		throw_charge_changed.emit(0.0, false)
func _reset_held_state() -> void:
	_held_body = null
	_held_weight = HoldWeight.NONE
	_held_original_mask = 0
	_held_original_freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	_follow.reset()
	_collision.set_held(null)
