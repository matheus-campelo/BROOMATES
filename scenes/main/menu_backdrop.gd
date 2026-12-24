class_name MenuBackdrop
extends "res://scenes/main/graphics_preset.gd"
## The home island at golden hour, behind the main menu and the lobby. One set
## for both, so opening a room is a camera move and never a cut.
##
## Tree: Backdrop (Node3D)
##       |- WorldEnvironment, Sun      (names graphics_preset.gd looks for)
##       |- Camera, and MenuView and LobbyView (Marker3D it flies to)
##       |- Home (island, dock, hat house, menu_tree.tscn in two colors),
##       |    Market, Rocks, Clouds (menu_cloud.tscn)
##       '- Flyby (BroomFlyby)

const CLOUD_SPEED: float = 0.35
const CLOUD_LIMIT_X: float = 44.0
## The arena's reach leaves blocky edges here, where every shadow is close by.
const SHADOW_REACH: float = 30.0

var _view: Transform3D
var _glide: Tween = null
var _time: float = 0.0

@onready var flyby: BroomFlyby = $Flyby
@onready var _camera: Camera3D = $Camera
@onready var _clouds: Node3D = $Clouds
@onready var _rocks: Node3D = $Rocks
@onready var _market: Node3D = $Market


func _ready() -> void:
	super._ready()
	_open_the_sky()
	($Sun as DirectionalLight3D).directional_shadow_max_distance = SHADOW_REACH
	_view = _camera.transform
	($Home/ParkedBroom as Marker3D).add_child(BroomFlyby.broom_visual())


func _process(delta: float) -> void:
	_time += delta
	var sway: Vector3 = Vector3(sin(_time * 0.31) * 0.12, sin(_time * 0.47) * 0.07, 0.0)
	_camera.transform = _view.translated_local(sway)
	for cloud: Node3D in _clouds.get_children():
		cloud.position.x += CLOUD_SPEED * delta
		if cloud.position.x > CLOUD_LIMIT_X:
			cloud.position.x = -CLOUD_LIMIT_X
	for index: int in _rocks.get_child_count():
		var rock: Node3D = _rocks.get_child(index) as Node3D
		rock.position.y += cos(_time * 0.6 + index * 1.7) * 0.18 * delta
	_market.position.y += cos(_time * 0.4) * 0.14 * delta


func glide_to(view_name: StringName, seconds: float) -> void:
	var from: Transform3D = _view
	var to: Transform3D = (get_node(NodePath(view_name)) as Marker3D).transform
	if _glide != null:
		_glide.kill()
	_glide = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_glide.tween_method(func(weight: float) -> void:
		_view = from.interpolate_with(to, weight), 0.0, 1.0, seconds)


## The arena's environment with a sky for islands in the air: its fog hides the
## sky, and its sky has a brown ground where here there is only more air.
func _open_the_sky() -> void:
	var world: WorldEnvironment = $WorldEnvironment
	var air: Environment = world.environment.duplicate_deep(Resource.DEEP_DUPLICATE_ALL) as Environment
	var sky: ProceduralSkyMaterial = air.sky.sky_material as ProceduralSkyMaterial
	sky.sky_top_color = Color(0.06, 0.42, 0.82)
	sky.sky_horizon_color = Color(1.0, 0.78, 0.45)
	sky.sky_curve = 0.12
	sky.ground_horizon_color = sky.sky_horizon_color
	sky.ground_bottom_color = Color(0.96, 0.60, 0.42)
	air.fog_sky_affect = 0.0
	air.volumetric_fog_enabled = false
	air.adjustment_enabled = true
	air.adjustment_saturation = 1.22
	world.environment = air
