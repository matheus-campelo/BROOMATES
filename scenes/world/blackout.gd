class_name Blackout
extends Node
## The route without power (GDD 4.2, CONTRACTS 7.11). On the island only lanterns and
## toasters give light, those of the group warding_lights: the sun, most of the sky, the
## lamps, the altars and the neons are out. The Guild lends each wizard a lantern until the
## night ends: it hangs from the belt, so it takes no hand and falls along with the wizard.
##
## Tree: OnlineWorld
##       |- WizardPlayer and every other wizard of the group players
##       |     ... > Skeleton3D > LentLantern (BoneAttachment3D, lent_lantern.tscn)
##       |- Route > Island, GeneratedModules; PuzzleSync > HighAltar
##       |- MarketLight, RouteChoice
##       '- Blackout (Node, after all of them)

const Look: GDScript = preload("res://scenes/main/graphics_preset.gd")
const LANTERN: PackedScene = preload("res://scenes/player/lent_lantern.tscn")
const LANTERNS: StringName = &"lent_lanterns"
## What the lot's wires feed: its signs and shop windows. They glow in another color than
## their own, so MeshMerge leaves each in a mesh of its own, which power does not reach.
const WIRED: Array[Material] = [
	preload("res://assets/materials/broom_lamp.tres"),
	preload("res://assets/materials/neon_coral.tres"),
	preload("res://assets/materials/neon_mint.tres"),
	preload("res://assets/materials/window_glow.tres"),
]

## Those of the island that go out.
var _lamps: Array[Light3D] = []
var _is_on: bool = false

@onready var _market: MarketLight = $"../MarketLight"
@onready var _routes: RouteChoice = $"../RouteChoice"
@onready var _route: Route = $"../Route"


func _ready() -> void:
	set_process(false)
	for place: Node in [_route, $"../PuzzleSync"]:
		_lamps.append_array(place.find_children("*", "Light3D", true, false).filter(
				func(lamp: Node) -> bool: return not lamp.is_in_group(RiftShadow.LIGHTS)))
	_routes.tonight_changed.connect(_follow_route)
	_follow_route()


## Whoever comes in the middle of the raid gets one too. The greybox of a wizard whose model is
## missing has no belt.
func _process(_delta: float) -> void:
	for wizard: Node in get_tree().get_nodes_in_group(&"players"):
		var skeleton: Skeleton3D = (wizard.get_node(^"VisualRoot") as WizardVisual).get_skeleton()
		if skeleton != null and not skeleton.has_node(^"LentLantern"):
			var lantern: Node3D = LANTERN.instantiate() as Node3D
			MeshMerge.merge(lantern)
			skeleton.add_child(lantern)


func _follow_route() -> void:
	if _routes.tonight.blackout_enabled == _is_on:
		return
	_is_on = not _is_on
	set_process(_is_on)
	_market.mood = Look.Mood.BLACKOUT if _is_on else Look.Mood.MARKET
	for lamp: Light3D in _lamps:
		lamp.visible = not _is_on
	for mesh: MeshInstance3D in _route.find_children("*", "MeshInstance3D", true, false):
		mesh.set_instance_shader_parameter(&"power", 0.0 if _is_on else 1.0)
		if mesh.get_parent() == _route.island and mesh.material_override in WIRED:
			mesh.visible = not _is_on
	for words: Label3D in _route.island.find_children("*", "Label3D"):
		words.shaded = _is_on and words.owner == _route.island
	if not _is_on:
		get_tree().call_group(LANTERNS, &"queue_free")
