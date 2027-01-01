class_name Gust
extends Node3D
## A cloud that blows across the way, always in the same turns (GDD 4.3): it rests, draws
## breath until its cheeks are full and lit while the first light streaks show where the wind
## will go, and only then blows. Whoever has it says what time it is and what the wind moves.
##
## Tree: Gust (Node3D, gust.tscn; blows along -Z)
##       |- Cloud (crossing_gust_cloud.glb) > Body, whose cheeks glow, and Mouth
##       '- FanGust (made here, as wide and as long as its data says)

enum Phase { REST, WARN, BLOW }

const SHOW_M: float = 75.0
const LINES: int = 40
const LINE_SIZE: float = 2.2
const LINES_S: float = 0.8
## The streaks before the wind: few and slow.
const HINT_SHARE: float = 0.2
const HINT_SPEED: float = 0.45
const FULL: Vector3 = Vector3(1.22, 1.3, 1.2)
const EMPTY: Vector3 = Vector3(0.9, 0.86, 1.25)
const LEAN_M: float = 1.4

@export var data: RouteData

## Of the wind of an ordinary night. More of it, and the cloud is larger and its streaks run
## faster, so that whoever looks knows before it blows.
var strength: float = 1.0
var phase: Phase = Phase.REST

var _wind: FanGust = FanGust.new()
## The one mesh that MeshMerge makes of all but the mouth.
var _body: MeshInstance3D = null

@onready var _audio: AudioManagerNode = get_node(^"/root/AudioManager")
@onready var _cloud: Node3D = $Cloud
@onready var _mouth: MeshInstance3D = $Cloud/Mouth


func _ready() -> void:
	for piece: Node in _cloud.find_children("*", "MeshInstance3D", true, false):
		# Its shadow would fall into the abyss, where nobody sees it.
		(piece as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	MeshMerge.merge(_cloud, [_mouth], SHOW_M)
	_mouth.visibility_range_end = SHOW_M
	_body = _cloud.get_child(-1) as MeshInstance3D
	_wind.name = &"FanGust"
	_wind.lines = LINES
	_wind.line_size = LINE_SIZE
	_wind.lifetime_s = LINES_S
	_wind.mouth_m = data.gust_width_m * 0.5
	_wind.reach_m = data.gust_reach_m
	_wind.show_m = SHOW_M
	add_child(_wind)


## One physics tick, on every computer.
func run(time_s: float) -> void:
	var at_s: float = fposmod(time_s, data.gust_cycle_s())
	var now: Phase = Phase.REST if at_s < data.gust_rest_s \
			else Phase.WARN if at_s < data.gust_rest_s + data.gust_warn_s else Phase.BLOW
	if now != phase:
		phase = now
		_wind.set_blowing(phase != Phase.REST, HINT_SHARE if phase == Phase.WARN else 1.0,
				HINT_SPEED if phase == Phase.WARN else strength)
		if phase != Phase.REST:
			_sound(&"gust_breath" if phase == Phase.WARN else &"gust_blow")
	_puff(at_s)


## m/s2 that the wind gives to what is there right now and does not resist it.
func wind_at(place: Vector3) -> Vector3:
	var there: Vector3 = to_local(place)
	if (phase != Phase.BLOW or there.z > 0.0 or there.z < -data.gust_reach_m
			or Vector2(there.x, there.y).length() > data.gust_width_m * 0.5):
		return Vector3.ZERO
	return -global_basis.z * data.gust_push * strength


## How lit its cheeks are, from 0 to 1: full just before it blows.
func glow() -> float:
	return _body.get_instance_shader_parameter(&"power")


## The cloud swells, lights up and leans back with its breath, and empties itself forwards.
func _puff(at_s: float) -> void:
	var breath: float = clampf((at_s - data.gust_rest_s) / data.gust_warn_s, 0.0, 1.0)
	var blown: float = clampf((at_s - data.gust_rest_s - data.gust_warn_s) / data.gust_blow_s,
			0.0, 1.0)
	var idle: Vector3 = Vector3.ONE * (1.0 + 0.02 * sin(at_s * 3.0))
	var lit: float = ease(breath, 0.6)
	var size: Vector3 = idle.lerp(FULL, lit)
	var lean: float = LEAN_M * lit
	if blown > 0.0:
		# Out in one go, and back to rest by the end of it.
		var out: float = minf(blown * 8.0, 1.0)
		lit = 1.0 - out
		size = FULL.lerp(EMPTY, out).lerp(Vector3.ONE, smoothstep(0.6, 1.0, blown))
		lean = lerpf(LEAN_M, -LEAN_M, out) * (1.0 - smoothstep(0.6, 1.0, blown))
	_body.set_instance_shader_parameter(&"power", lit)
	_cloud.scale = size * sqrt(strength)
	_cloud.position.z = lean
	_cloud.rotation.z = 0.05 * sin(at_s * 42.0) * breath * float(phase == Phase.WARN)
	_mouth.scale = Vector3.ONE * lerpf(0.45, 1.0, minf(blown * 8.0, 1.0)
			* (1.0 - smoothstep(0.7, 1.0, blown)))


## Three clouds blow all night: one that nobody can hear would only take a voice away from
## what is near.
func _sound(sfx_id: StringName) -> void:
	var ears: Camera3D = get_viewport().get_camera_3d()
	if ears != null and ears.global_position.distance_to(global_position) < AudioManagerNode.REACH_M:
		_audio.play_at(sfx_id, global_position)
