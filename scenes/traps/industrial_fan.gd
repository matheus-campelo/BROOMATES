class_name IndustrialFan
extends StaticBody3D
## Blows whatever is in front of it away (GDD 5.2), in a cycle that everybody can read: it
## rests, warns with its lamp and the rising hum of its blades, and blows. TrapSync says what
## time it is. A wall in between shelters. Each computer pushes its own wizards and every hat
## it shows, and the host the rest (CONTRACTS 7.13).
##
## Tree: IndustrialFan (StaticBody3D, layers world_static, trap_hazard and vision_occluder;
##       it blows along -Z)
##       |- CollisionShape3D, Visual (trap_industrial_fan.glb)
##       |- Rotor (Node3D, where the Blades of the model go), Lamp (MeshInstance3D)
##       |- Wind (Area3D, sees the layers 2 to 6) > CollisionShape3D
##       '- Mouth (Marker3D) > FanGust

enum Phase { REST, WARN, BLOW }

const REST_S: float = 3.0
const WARN_S: float = 1.4
const BLOW_S: float = 2.6
const CYCLE_S: float = REST_S + WARN_S + BLOW_S
## m/s2, right in front of it and where the wind ends. Nobody runs against the first, and
## loot slides on the floor even at the second.
const NEAR_PUSH: float = 18.0
const FAR_PUSH: float = 12.0
const REACH_M: float = 6.0
const BLINK_S: float = 0.28
const IDLE_SPIN: float = 0.06
const SPIN_RAD_PER_S: float = 26.0
const SHOW_M: float = FanGust.SHOW_M

var phase: Phase = Phase.REST

var _spin: float = IDLE_SPIN
var _hum: AudioStreamPlayer3D = null

@onready var _rotor: Node3D = $Rotor
@onready var _lamp: MeshInstance3D = $Lamp
@onready var _wind: Area3D = $Wind
@onready var _mouth: Marker3D = $Mouth
@onready var _gust: FanGust = $Mouth/FanGust


func _ready() -> void:
	$Visual/Blades.reparent(_rotor)
	MeshMerge.merge($Visual as Node3D, [], SHOW_M)
	MeshMerge.merge(_rotor, [], SHOW_M)
	_hum = (get_node(^"/root/AudioManager") as AudioManagerNode).player_on(&"fan_wind", _mouth)


## One physics tick, on every computer.
func run(time_s: float, delta: float) -> void:
	var at_s: float = fposmod(time_s, CYCLE_S)
	phase = Phase.REST if at_s < REST_S else Phase.WARN if at_s < REST_S + WARN_S else Phase.BLOW
	_lamp.visible = phase == Phase.BLOW or (phase == Phase.WARN
			and fmod(at_s, BLINK_S) < BLINK_S * 0.5)
	_spin = move_toward(_spin, IDLE_SPIN if phase == Phase.REST else 1.0, delta / WARN_S)
	_rotor.rotate_z(SPIN_RAD_PER_S * _spin * delta)
	_hum.pitch_scale = 0.5 + 0.5 * _spin
	if _hum.playing != (_spin > IDLE_SPIN):
		_hum.playing = not _hum.playing
	_gust.set_blowing(phase == Phase.BLOW)
	if phase == Phase.BLOW:
		for body: Node3D in _wind.get_overlapping_bodies():
			_blow(body)


func _blow(body: Node3D) -> void:
	var way: Vector3 = -global_basis.z
	var away_m: float = way.dot(body.global_position - _mouth.global_position)
	var push: Vector3 = way * lerpf(NEAR_PUSH, FAR_PUSH, clampf(away_m / REACH_M, 0.0, 1.0))
	if not WinchAim.is_free(get_world_3d(), _mouth.global_position, AimRing.middle_of(body),
			body as PhysicsBody3D, WinchAim.WALL_LAYER_BIT):
		return
	var wizard: WizardPlayer = body as WizardPlayer
	var enemy: BaseEnemy = body as BaseEnemy
	var loose: RigidBody3D = body as RigidBody3D
	if wizard != null:
		wizard.air.push += push
	elif enemy != null:
		enemy.push += push
	elif loose != null and not loose.freeze and (body is DetachedProp or multiplayer.is_server()):
		loose.apply_central_force(push * loose.mass)
