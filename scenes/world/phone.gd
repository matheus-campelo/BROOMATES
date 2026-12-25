class_name Phone
extends Node3D
## The street phone of the village: whoever uses it calls friends into the room, which
## they enter in the middle of a night too. The home island is where one player trains
## alone, and this is the way from there to an expedition (GDD 3.6).
##
## Tree: Phone (phone.tscn, in hub_island.tscn)
##       |- Body (StaticBody3D), Hood, Handset (Node3D)
##       |- Reach (Interactable)
##       '- Screen (FittedLayer) > Panel (PhonePanel)

const RING_ANGLE: float = 0.14

var _swing: Tween = null

@onready var _audio: AudioManagerNode = get_node(^"/root/AudioManager")
@onready var _handset: Node3D = $Handset
@onready var _hood: Node3D = $Hood
@onready var _panel: PhonePanel = $Screen/Panel


func _ready() -> void:
	($Reach as Interactable).used.connect(_on_used)
	# The model's own hood and handset follow these two (RemoteTransform3D).
	MeshMerge.merge($Model as Node3D, [$Model/Hood, $Model/Handset])


func _on_used(wizard: WizardPlayer) -> void:
	_audio.play_at(&"bell", global_position)
	_ring()
	_panel.player = wizard.get_node(^"PlayerInput") as PlayerInput
	_panel.set_open(true)


func _ring() -> void:
	if _swing != null:
		_swing.kill()
	_swing = create_tween()
	for turn: float in [1.0, -1.0, 0.7, -0.6, 0.3, 0.0]:
		_swing.tween_property(_handset, ^"rotation:z", turn * RING_ANGLE, 0.06)
		_swing.parallel().tween_property(_hood, ^"rotation:z", -turn * RING_ANGLE * 0.25, 0.06)
