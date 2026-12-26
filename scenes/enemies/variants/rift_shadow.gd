class_name RiftShadow
extends BaseEnemy
## The Rift Shadow (GDD 5.1, CONTRACTS 7.15): it comes when the raid clock ends and goes for
## whoever is still on foot on the island, through walls and shelves, slowly at first. No
## spell and no trap touches it. A lit lantern or toaster beside it slows it down, and nothing
## stops it.
##
## Tree: RiftShadow (base_enemy.tscn, on no layer and in none of its groups)
##       '- Visual (RiftShadowLook) > Model (enemy_rift_shadow.glb),
##          Gloom (OmniLight3D that takes light away)
## Its state is CHASE, or STUNNED while a light slows it.

## Host only: this wizard is in its hands.
signal caught(wizard: CharacterBody3D)

## The lights that slow it, each as far as it shines (CONTRACTS 3).
const LIGHTS: StringName = &"warding_lights"
const LIT_SHARE: float = 0.2
## From its first speed to its last one: time enough to run to the broom from anywhere.
const RUSH_S: float = 90.0
const TOUCH_M: float = 1.1
const SPEED_UP_MPS2: float = 4.0
## How long it stays where it caught somebody, or it would wait for them at the broom.
const SATED_S: float = 4.0

var _out_s: float = 0.0
var _sated_s: float = 0.0


func _ready() -> void:
	remove_from_group(GROUP)
	remove_from_group(&"noise_listeners")
	state = State.CHASE


func _physics_process(delta: float) -> void:
	_out_s += delta
	_sated_s -= delta
	var is_lit: bool = _is_in_light()
	if is_lit != (state == State.STUNNED):
		_enter(State.STUNNED if is_lit else State.CHASE)
	var prey: CharacterBody3D = EnemyPrey.nearest(get_tree(), global_position, data.patrol_m)
	var way: Vector3 = Vector3.ZERO
	if prey != null and _sated_s <= 0.0:
		way = prey.global_position - global_position
		rotation.y = rotate_toward(rotation.y, atan2(-way.x, -way.z), TURN_RAD_S * delta)
		if way.length() <= TOUCH_M:
			_sated_s = SATED_S
			caught.emit(prey)
	velocity = velocity.move_toward(way.normalized() * pace(is_lit), SPEED_UP_MPS2 * delta)
	global_position += velocity * delta


func pace(is_lit: bool) -> float:
	var full: float = lerpf(data.patrol_mps, data.hurry_mps, clampf(_out_s / RUSH_S, 0.0, 1.0))
	return full * (LIT_SHARE if is_lit else 1.0)


func _is_in_light() -> bool:
	var middle: Vector3 = global_position + Vector3.UP * height() * 0.5
	return get_tree().get_nodes_in_group(LIGHTS).any(func(light: OmniLight3D) -> bool:
		return (light.is_visible_in_tree()
				and light.global_position.distance_to(middle) <= light.omni_range))
