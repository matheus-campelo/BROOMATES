class_name PullArrows
extends Node3D
## Who pulls the broom where: one arrow for each way of each seat, in the seat's color,
## growing with the pull, and while somebody pulls a ball that goes where the sum goes.
## The ball turns gold when both pull together, which is when the turbo works.
##
## Tree: Broom > PullArrows (Node3D, behind the crew, where every camera looks)
##       |- Arrow1..4 (Node3D) > HeadMesh, TailMesh (MeshInstance3D)
##       '- NetMesh (MeshInstance3D)

const SEAT_COLORS: Array[Color] = [HudTheme.AMBER, HudTheme.BAR_FILL]
const REACH_M: Vector2 = Vector2(1.05, 0.85)
const KICK_M: float = 0.22
## Further down, the prompt at the bottom of the screen covers the arrow.
const LOWEST_M: float = -0.6
const REST_SCALE: float = 0.62
const PULLED_SCALE: float = 1.25
const REST_GLOW: float = 0.12
const PULLED_GLOW: float = 0.55
const NET_REACH_M: float = 0.6

var _paint: Array[StandardMaterial3D] = []

@onready var _broom: Broom = get_parent() as Broom
@onready var _arrows: Array[Node3D] = [$Arrow1, $Arrow2, $Arrow3, $Arrow4]
@onready var _net: MeshInstance3D = $NetMesh
@onready var _net_paint: StandardMaterial3D = _net.material_override.duplicate() as StandardMaterial3D


func _ready() -> void:
	for color: Color in SEAT_COLORS:
		for way: int in 2:
			_paint.append(_painted(color))
	for index: int in _arrows.size():
		for mesh: Node in _arrows[index].get_children():
			(mesh as MeshInstance3D).material_override = _paint[index]
	_net.material_override = _net_paint
	_broom.crew_changed.connect(_follow_flight)
	_follow_flight()


func _follow_flight() -> void:
	visible = _broom.get_crew().get_pulls().is_on()
	set_process(visible)


func _process(_delta: float) -> void:
	var pulls: BroomPulls = _broom.get_crew().get_pulls()
	var firmest: float = 0.0
	for index: int in _arrows.size():
		var seat: int = index / 2
		var way: Vector2 = BroomPulls.WAYS[_broom.get_seat_definition(seat).axis][index % 2]
		var strength: float = pulls.strengths(seat)[index % 2]
		_show_pull(index, way.normalized(), strength)
		firmest = maxf(firmest, strength)
	var net: Vector2 = pulls.net()
	var together: float = smoothstep(BroomPulls.CLEAN, 0.8, net.length()) if pulls.is_clean() else 0.0
	_net.position = Vector3(net.x, net.y, 0.0) * NET_REACH_M
	_net.visible = firmest > 0.01
	_net.scale = Vector3.ONE * firmest * lerpf(0.8, 1.35, together)
	_net_paint.albedo_color = HudTheme.CREAM.lerp(HudTheme.AMBER, together)
	_net_paint.emission = _net_paint.albedo_color
	_net_paint.emission_energy_multiplier = lerpf(REST_GLOW, PULLED_GLOW, together)


func _show_pull(index: int, way: Vector2, strength: float) -> void:
	var arrow: Node3D = _arrows[index]
	var place: Vector2 = way * (REACH_M + Vector2.ONE * KICK_M * strength)
	arrow.position = Vector3(place.x, maxf(place.y, LOWEST_M), 0.0)
	arrow.rotation.z = atan2(-way.x, way.y)
	arrow.scale = Vector3.ONE * lerpf(REST_SCALE, PULLED_SCALE, strength)
	_paint[index].emission_energy_multiplier = lerpf(REST_GLOW, PULLED_GLOW, strength)


static func _painted(color: Color) -> StandardMaterial3D:
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.albedo_color = color
	paint.roughness = 0.8
	paint.no_depth_test = true  # the straw would hide the arrow that points down
	paint.emission_enabled = true
	paint.emission = color
	return paint
