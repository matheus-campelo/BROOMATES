class_name GeneratorMotor
extends ItemUse
## The portable generator gives power to whatever door is close (PowerDoor) for as long as
## it runs, and its hum tells everybody where it is (GDD 3.5).
##
## Tree: Use (this) > Engine (Node3D that shakes > MeshInstance3D), Bulb (MeshInstance3D)

const RUNNING: StringName = &"running_generators"
const SHAKE_M: float = 0.008
const SHAKE_RATE: float = 70.0

@export var bulb_on: Material

@onready var _engine: Node3D = $Engine
@onready var _bulb: MeshInstance3D = $Bulb


func _ready() -> void:
	super()
	set_process(false)


func _process(_delta: float) -> void:
	_engine.position.y = sin(RoomClock.real() * SHAKE_RATE) * SHAKE_M


func _switched() -> void:
	super()
	set_process(is_on)
	_bulb.material_override = bulb_on if is_on else null
	if is_on:
		add_to_group(RUNNING)
	else:
		remove_from_group(RUNNING)
