class_name CarryHands
extends Node3D
## What the hands of every wizard do on every computer: hold one body in front of the
## torso, let go of it, reach into the broom's basket, and raise the grimoire or the
## contract to read. PlayerHands adds the player who decides when.
##
## A second wizard can take the other end of a heavy one (GDD 3.3): it stays in front of
## whoever picked it up, and both walk as with a light one while the helper keeps close.
##
## Carry ancora no facing do corpo, nunca no yaw da camera. Item recebe o delta rigido
## do hold frame + amortecimento: <=0,15 m do alvo andando/girando. Alvo clampado
## contra parede.
##
## Tree: WizardPlayer or RemoteWizard > HandsController (Node3D) > HoldPoint (Marker3D),
##       GuildContract (guild_contract.tscn)

signal item_grabbed(body: RigidBody3D, weight_mode: int)
signal item_released(body: RigidBody3D)

enum HoldWeight { NONE, LIGHT, HEAVY }

const PLAYER_LAYER_BIT: int = 2
const CHEST_HEIGHT: float = CarryCollision.CHEST_HEIGHT
## What the host allows a guest, whose wizard is a moment ahead of what the host sees.
const REACH_M: float = 4.2
## The same for the helper of a heavy one, chest to middle, before they lose hold of it.
const SHARE_M: float = 3.2

@export var hold_distance_light: float = 1.05
@export var hold_distance_heavy: float = 1.25
@export var follow_rate_light: float = 20.0  # 1/s; maior = mais colado
@export var follow_rate_heavy: float = 12.0  # pesado segue mais devagar
@export var min_throw_speed_light: float = 5.5
@export var max_throw_speed_light: float = 14.5
@export var min_throw_speed_heavy: float = 3.5
@export var max_throw_speed_heavy: float = 9.0
@export var throw_carrier_inherit: float = 0.5
@export var drop_velocity_inherit: float = 0.85  # fracao da vel. do mago ao soltar

var raised: RaisedPage = RaisedPage.new()
var _collision: CarryCollision = CarryCollision.new()
var _held_body: RigidBody3D = null
var _held_weight: HoldWeight = HoldWeight.NONE
var _held_layer: int = 0
var _held_mask: int = 0
var _held_freeze_mode: RigidBody3D.FreezeMode = RigidBody3D.FREEZE_MODE_STATIC
var _follow: HeldItemFollow = HeldItemFollow.new()
## Who has the other end of what these hold, and whose load these help with.
var _helper: CarryHands = null
var _helping: CarryHands = null

@onready var _hold_point: Marker3D = $HoldPoint
@onready var _facing: Node3D = $"../VisualRoot"


static func of(wizard: Node) -> CarryHands:
	return wizard.get_node(^"HandsController") as CarryHands


func _ready() -> void:
	process_physics_priority = 2  # held transform apos arbitro (grab)
	_collision.setup(get_parent() as CollisionObject3D)
	_follow.setup(_collision)
	raised.setup(_hold_point, $GuildContract)


## What the arms look like they hold: one hand on what is read (GDD 3.1).
func get_hold_weight() -> HoldWeight:
	return HoldWeight.HEAVY if is_helping() else HoldWeight.LIGHT if raised.is_up() else _held_weight
## What the legs feel: a heavy one weighs little between two.
func get_burden() -> HoldWeight:
	return HoldWeight.LIGHT if is_helping() or is_shared() else get_hold_weight()
func is_shared() -> bool: return get_helper() != null
func is_helping() -> bool: return is_instance_valid(_helping)
func get_helper() -> CarryHands: return _helper if is_instance_valid(_helper) else null
## The heavy one in somebody else's hands that these help with, or null.
func get_helped_body() -> RigidBody3D: return _helping.get_held_body() if is_helping() else null
func is_busy() -> bool: return is_holding() or is_helping()
func has_room_for_contract() -> bool: return _held_weight != HoldWeight.HEAVY and not is_helping()
func is_holding() -> bool: return _held_body != null and is_instance_valid(_held_body)
func get_held_body() -> RigidBody3D: return _held_body if is_holding() else null


## Alvo real das maos (clampado); item->alvo e o criterio de "nas maos".
func get_hold_target_position() -> Vector3:
	return _follow.hold_target if is_holding() else _hold_point.global_position


func _physics_process(delta: float) -> void:
	rotation.y = _facing.global_rotation.y
	if _held_body != null and not is_instance_valid(_held_body):
		_forget_held()
	raised.lift(delta, get_held_body())
	if is_holding():
		var heavy: bool = _held_weight == HoldWeight.HEAVY
		_follow.update(delta, _held_body, _hold_point, _chest_position(),
				raised.distance_m(hold_distance_heavy if heavy else hold_distance_light),
				_hold_pitch() + raised.rise_m(), CHEST_HEIGHT,
				follow_rate_heavy if heavy and not is_shared() else follow_rate_light)
	(_facing as WizardVisual).reach(_follow.get_shift_m())


## The hands of whoever carries that body, or null.
static func on(body: RigidBody3D) -> CarryHands:
	for wizard: Node in body.get_tree().get_nodes_in_group(&"players"):
		if of(wizard).get_held_body() == body: return of(wizard)
	return null


func take(body: RigidBody3D) -> void:
	var carrier: CarryHands = on(body)
	if carrier == null:
		grab_body(body)
	else:
		carrier.share_with(self)


## Those hands get the other end of what these hold; null leaves these alone with it.
func share_with(helper: CarryHands) -> void:
	if helper == get_helper(): return
	if is_shared():
		_helper._helping = null
		(_helper.get_parent() as PhysicsBody3D).remove_collision_exception_with(_held_body)
	_helper = helper
	if helper != null:
		helper._helping = self
		(helper.get_parent() as PhysicsBody3D).add_collision_exception_with(_held_body)


func stop_helping() -> void:
	if is_helping(): _helping.share_with(null)


## A helper who fell behind, over, or sat down has let go.
func drop_lost_helper() -> void:
	if not is_shared(): return
	var helper: Node = _helper.get_parent()
	if (bool(helper.call(&"is_tumbled")) or SeatController.of(helper).is_seated()
			or _helper._chest_position().distance_to(_held_body.global_position) > SHARE_M):
		share_with(null)


## Whether these hands could take that body from where they are.
func can_reach(body: RigidBody3D) -> bool:
	return _chest_position().distance_to(body.global_position) <= REACH_M \
			and _collision.has_line_of_sight(_chest_position(), body.global_position)


## While it is held nobody else's hands find it (group), and no winch and no magnet (layers).
func grab_body(rb: RigidBody3D) -> void:
	if rb == null or not is_instance_valid(rb): return
	stop_helping()
	if is_holding(): release_held(_drop_velocity())
	_held_body = rb
	_held_layer = rb.collision_layer
	_held_mask = rb.collision_mask
	_held_freeze_mode = rb.freeze_mode
	_held_weight = HoldWeight.HEAVY if bool(rb.get_meta(&"heavy", false)) else HoldWeight.LIGHT
	_collision.set_held(rb)
	_follow.reset()
	_follow.hold_target = rb.global_position
	rb.remove_from_group(&"grabbable")
	rb.linear_velocity = Vector3.ZERO
	rb.angular_velocity = Vector3.ZERO
	rb.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	rb.freeze = true
	rb.collision_layer = _held_layer & ~(WinchAim.TARGET_LAYER_BIT | SharedCrate.METAL_LAYER_BIT)
	rb.collision_mask = _held_mask & ~PLAYER_LAYER_BIT
	# Item nas maos nao empurra o mago (clamp traz a caixa p/ a capsula).
	(get_parent() as PhysicsBody3D).add_collision_exception_with(rb)
	item_grabbed.emit(rb, int(_held_weight))


func release_held(launch_velocity: Vector3) -> void:
	if _held_body == null: return
	share_with(null)
	var released: RigidBody3D = _held_body
	var layer: int = _held_layer
	var mask: int = _held_mask
	var freeze_mode: RigidBody3D.FreezeMode = _held_freeze_mode
	_forget_held()
	if is_instance_valid(released):
		(get_parent() as PhysicsBody3D).remove_collision_exception_with(released)
		released.add_to_group(&"grabbable")
		released.freeze = false
		released.freeze_mode = freeze_mode
		released.collision_layer = layer
		released.collision_mask = mask
		released.linear_velocity = launch_velocity
		released.angular_velocity = Vector3.ZERO  # destino sem spin surpresa
		item_released.emit(released)


func force_drop() -> void:
	stop_helping()
	release_held(_carrier_velocity() * 0.5)


## Perto da vassoura ancorada guarda no cesto (BroomCargo); longe ou com o cesto
## cheio, solta.
func put_down() -> void:
	if is_helping():
		stop_helping()
		return
	var cargo: BroomCargo = BroomCargo.find_deposit_target(get_tree(), global_position)
	if cargo == null:
		release_held(_drop_velocity())
		return
	var body: RigidBody3D = _held_body
	release_held(Vector3.ZERO)
	cargo.deposit(body, global_position)


## Tira a ultima caixa do cesto. False sem caixa por perto.
func take_out() -> bool:
	var cargo: BroomCargo = BroomCargo.find_retrieve_target(get_tree(), global_position)
	if cargo == null: return false
	grab_body(cargo.retrieve())
	return true


## Velocidade de arremesso p/ carga 0..1: mira + arco + heranca parcial.
func throw_velocity(aim: Vector3, charge: float) -> Vector3:
	var heavy: bool = _held_weight == HoldWeight.HEAVY
	var speed: float = lerpf(
			min_throw_speed_heavy if heavy else min_throw_speed_light,
			max_throw_speed_heavy if heavy else max_throw_speed_light,
			clampf(charge, 0.0, 1.0))
	var carrier_flat: Vector3 = _carrier_velocity() * Vector3(1.0, 0.0, 1.0)
	return (aim + Vector3(0.0, 0.25, 0.0)).normalized() * speed \
			+ carrier_flat * throw_carrier_inherit


## How far up the hands lift what they hold.
func _hold_pitch() -> float: return 0.0
func _carrier_velocity() -> Vector3: return (get_parent() as CharacterBody3D).velocity
func _drop_velocity() -> Vector3:
	return (_carrier_velocity() * drop_velocity_inherit).limit_length(10.0)


func _chest_position() -> Vector3:
	return global_position + Vector3(0.0, CHEST_HEIGHT, 0.0)


func _forget_held() -> void:
	_held_body = null
	_held_weight = HoldWeight.NONE
	_follow.reset()
	_collision.set_held(null)
