class_name BroomFlyby
extends Node3D
## Two apprentices riding laps around the home island, for the main menu.
##
## Tree: Flyby (Node3D) > Rig (Node3D, moved along the lap)
##       '- broom visual, two WizardVisual, TurboTrail (built here)

const BROOM_SCENE: PackedScene = preload("res://scenes/vehicles/broom.tscn")
const WIZARD_SCENE: PackedScene = preload("res://scenes/player/wizard_puppet.tscn")
const TRAIL_SCENE: PackedScene = preload("res://scenes/vfx/turbo_trail.tscn")
const LAP_SEC: float = 15.0
const RADIUS: Vector2 = Vector2(9.0, 8.4)
const SEATS: Array[Vector3] = [Vector3(0.0, 0.45, -0.55), Vector3(0.0, 0.45, 0.5)]

var _angle: float = PI * 0.75
var _reach: float = 1.0
var _riders: Array[WizardVisual] = []
var _rig: Node3D = Node3D.new()
var _away: Tween = null


func _ready() -> void:
	add_child(_rig)
	_rig.add_child(broom_visual())
	for slot: int in SEATS.size():
		var rider: WizardVisual = WIZARD_SCENE.instantiate() as WizardVisual
		rider.set_color_variant(slot)
		rider.position = SEATS[slot]
		_rig.add_child(rider)
		_riders.append(rider)
	var trail: TurboTrail = TRAIL_SCENE.instantiate() as TurboTrail
	trail.position = Vector3(0.0, 0.0, 1.9)
	_rig.add_child(trail)
	trail.set_turbo(true, 0.7)
	_place(0.0)


func _process(delta: float) -> void:
	_place(delta)
	for rider: WizardVisual in _riders:
		rider.update_animation(delta, 0.0, true, 0.0, false, 0, false, true)


## They fly off when a room opens: the lobby shows the real players.
func set_away(away: bool) -> void:
	if _away != null:
		_away.kill()
	visible = true
	_away = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN if away else Tween.EASE_OUT)
	_away.tween_property(self, ^"_reach", 7.0 if away else 1.0, 1.8)
	if away:
		_away.tween_callback(hide)


func _place(delta: float) -> void:
	_angle += delta * TAU / LAP_SEC
	var lap: Vector3 = Vector3(cos(_angle) * RADIUS.x, 0.0, sin(_angle) * RADIUS.y)
	var heading: Vector3 = Vector3(-sin(_angle) * RADIUS.x, 0.0, cos(_angle) * RADIUS.y)
	lap.y = sin(_angle * 3.0) * 0.45
	heading.y = cos(_angle * 3.0) * 1.35
	_rig.position = lap * _reach
	_rig.basis = Basis.looking_at(heading.normalized()) * Basis(Vector3.BACK, -0.3)


## Only the look of the broom, without its body and flight script.
static func broom_visual() -> Node3D:
	var broom: Broom = BROOM_SCENE.instantiate() as Broom
	var visual: Node3D = broom.get_node(^"Visual") as Node3D
	broom.remove_child(visual)
	visual.owner = null
	for seat: Node3D in BroomCrew.place_seats(broom):
		broom.remove_child(seat)
		seat.owner = null
		visual.add_child(seat)
	broom.free()
	return visual
