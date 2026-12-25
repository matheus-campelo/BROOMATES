class_name AudioLocomotionPoller
extends RefCounted
## Polling de locomocao dos magos p/ SFX (extraido do AudioDirector
## pelo teto de linhas): passo por distancia percorrida, pulo e pouso
## com impacto, por mago ligado. Sentado/tombado nao gera som de pe.
## So detecta e pede play_at ao AudioManager; nao toca som.

const PANT_SEC: float = 0.75

var _audio: AudioManagerNode = null
var _loco: Dictionary = {}  # estado por instance_id


func _init(audio: AudioManagerNode) -> void:
	_audio = audio


func register_wizard(wizard: CharacterBody3D) -> void:
	_loco[wizard.get_instance_id()] = {}


func poll_all(delta: float) -> void:
	for id: int in _loco.keys():
		var wizard: CharacterBody3D = instance_from_id(id) as CharacterBody3D
		if wizard != null:
			_poll_wizard(wizard, delta)
			_poll_breath(wizard, delta)
		else:
			_loco.erase(id)


## Also aboard and on the ground: whoever sprinted there still has to breathe.
func _poll_breath(wizard: CharacterBody3D, delta: float) -> void:
	var state: Dictionary = _loco[wizard.get_instance_id()]
	var wait: float = float(state.get("pant", 0.0)) - delta
	if _flag(wizard, &"is_winded") and wait <= 0.0:
		_audio.play_at(&"pant", wizard.global_position)
		wait = PANT_SEC
	state["pant"] = maxf(wait, 0.0)


func _poll_wizard(wizard: CharacterBody3D, delta: float) -> void:
	var state: Dictionary = _loco[wizard.get_instance_id()] as Dictionary
	if _flag(wizard, &"is_seated") or _flag(wizard, &"is_tumbled"):
		state["primed"] = false
		_loco[wizard.get_instance_id()] = state
		return
	var on_floor: bool = _flag(wizard, &"is_grounded")
	var velocity: Vector3 = wizard.velocity
	var h_speed: float = Vector2(velocity.x, velocity.z).length()
	if not bool(state.get("primed", false)):
		_loco[wizard.get_instance_id()] = {
			"primed": true, "was_floor": on_floor,
			"fall_vy": velocity.y, "stride": 0.0, "pant": state.get("pant", 0.0),
		}
		return
	var was_floor: bool = bool(state.get("was_floor", true))
	var fall_vy: float = float(state.get("fall_vy", 0.0))
	var stride: float = float(state.get("stride", 0.0))
	if was_floor and not on_floor and velocity.y > 2.5:
		_audio.play_at(&"jump", wizard.global_position,
				clampf(velocity.y / 6.2, 0.5, 1.2))
		_audio.play_at(&"effort_light", wizard.global_position, 0.55)
	if not on_floor:
		fall_vy = minf(fall_vy, velocity.y)
	elif not was_floor and fall_vy < -2.0:
		var impact: float = clampf(absf(fall_vy) / 9.0, 0.35, 1.4)
		_audio.play_at(&"land", wizard.global_position, impact,
				lerpf(1.05, 0.8, impact / 1.4))
		fall_vy = 0.0
		stride = 0.0
	if on_floor and h_speed > 1.2:
		stride += h_speed * delta
		var stride_len: float = lerpf(2.0, 2.9,
				clampf((h_speed - 5.0) / 3.5, 0.0, 1.0))
		if stride >= stride_len:
			stride = 0.0
			var pace: float = h_speed / 5.2
			_audio.play_at(&"footstep", wizard.global_position, clampf(pace, 0.45, 1.3),
					0.92 + 0.12 * clampf(pace, 0.4, 1.8))
	_loco[wizard.get_instance_id()] = {
		"primed": true, "was_floor": on_floor,
		"fall_vy": fall_vy, "stride": stride, "pant": state.get("pant", 0.0),
	}


func _flag(node: Node, method: StringName) -> bool:
	return node.has_method(method) and bool(node.call(method))
