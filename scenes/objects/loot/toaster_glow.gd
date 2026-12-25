class_name ToasterGlow
extends ItemUse
## The cursed toaster lights a dark room for a while, and the pop of its toast stuns small
## enemies (GDD 3.5).
##
## Tree: Use (this) > Toast (Node3D > MeshInstance3D), Light (OmniLight3D)

const STUN_M: float = 4.0
const STUN_S: float = 3.0
const POP_M: float = 0.3
const REST_M: float = 0.1
const LIGHT_ENERGY: float = 3.5

var _pop: Tween = null

@onready var _toast: Node3D = $Toast
@onready var _light: OmniLight3D = $Light


func _switched() -> void:
	super()
	if is_on and multiplayer.is_server():
		stunned.emit(STUN_M, STUN_S)
	if _pop != null:
		_pop.kill()
	_pop = create_tween()
	if is_on:
		_light.visible = true
		_pop.tween_property(_toast, ^"position:y", POP_M, 0.09).set_ease(Tween.EASE_OUT)
		_pop.parallel().tween_property(_light, ^"light_energy", LIGHT_ENERGY, 0.12)
		_pop.tween_property(_toast, ^"position:y", REST_M, 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	else:
		_pop.tween_property(_toast, ^"position:y", 0.0, 0.3)
		_pop.parallel().tween_property(_light, ^"light_energy", 0.0, 0.5)
		_pop.tween_callback(_light.hide)
