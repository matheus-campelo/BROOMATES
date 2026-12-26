class_name Inspector
extends BaseEnemy
## The inspector of the Guilda Sombria (GDD 5.1, CONTRACTS 7.15): on its rounds and after every
## noise like any enemy, until it sees somebody with the grimoire or a valuable piece in
## hands. Then it is after them, faster than they walk and slower than they run, and stamps the
## seizure: what they had flies off and they fall over. The wind-up hen lures it even then.
##
## Tree: Inspector (inherits base_enemy.tscn) > Visual (InspectorVisual) >
##       enemy_inspector.glb

## What is worth at least this many coins is worth a stamp.
const VALUABLE_COINS: int = 60
const RAISE_M: float = 1.8
## Farther than where it raises the stamp, or one step back would always be enough.
const STAMP_M: float = 2.1
const RAISE_S: float = 0.55
const TOSS: Vector3 = Vector3(0.0, 4.0, -5.0)
## It fills in the form, and goes after nobody.
const FORM_S: float = 6.0
## After each squawk of the hen too.
const LURED_S: float = 1.5
## How long it goes on after somebody it does not see.
const UNSEEN_S: float = 3.0

var _suspect: CharacterBody3D = null
var _seen_at: Vector3 = Vector3.ZERO
var _unseen_s: float = 0.0
var _form_s: float = 0.0
var _was: State = State.IDLE

@onready var _audio: AudioManagerNode = get_node(^"/root/AudioManager")


func _ready() -> void:
	state_changed.connect(_sound)


func _act() -> Vector3:
	_form_s -= get_physics_process_delta_time()
	match state:
		State.CHASE:
			return _chase()
		State.ATTACK:
			return _raise_stamp()
		State.STUNNED:
			return super()
	if _form_s <= 0.0:
		_suspect = _find_suspect()
		if _suspect != null:
			_unseen_s = 0.0
			_go_to(_suspect.global_position, data.hurry_mps, State.CHASE)
	return super()


func _find_suspect() -> CharacterBody3D:
	for wizard: Node in get_tree().get_nodes_in_group(&"players"):
		if _is_smuggling(wizard as CharacterBody3D) and _sees(wizard as CharacterBody3D):
			return wizard as CharacterBody3D
	return null


## Aboard the broom nobody is stamped.
static func _is_smuggling(wizard: CharacterBody3D) -> bool:
	var goods: RigidBody3D = CarryHands.of(wizard).get_held_body()
	return (not SeatController.of(wizard).is_seated()
			and (goods is Grimoire or (goods is LootItem
			and (goods as LootItem).worth() >= VALUABLE_COINS)))


func _chase() -> Vector3:
	if not is_instance_valid(_suspect) or not _is_smuggling(_suspect):
		_look_where_it_was()
		return Vector3.ZERO
	if _sees(_suspect):
		_unseen_s = 0.0
		_seen_at = _suspect.global_position
		_agent.target_position = _seen_at
		if global_position.distance_to(_seen_at) < RAISE_M:
			_enter(State.ATTACK)
	else:
		_unseen_s += get_physics_process_delta_time()
		if _unseen_s > UNSEEN_S:
			_look_where_it_was()
			return Vector3.ZERO
	return Vector3.ZERO if _has_arrived() else _along() * _pace


func _look_where_it_was() -> void:
	_go_to(_seen_at, data.patrol_mps, State.INVESTIGATE)


## It keeps walking at them while the stamp goes up.
func _raise_stamp() -> Vector3:
	var way: Vector3 = Vector3.ZERO
	if is_instance_valid(_suspect):
		way = _suspect.global_position - global_position
	if _state_s < RAISE_S:
		return Vector3(way.x, 0.0, way.z).normalized() * data.patrol_mps
	if is_instance_valid(_suspect) and _is_smuggling(_suspect) and way.length() < STAMP_M \
			and _sees(_suspect):
		SpellEffect.knock_over(_suspect, global_basis * TOSS)
		_form_s = FORM_S
	_enter(State.IDLE)
	return Vector3.ZERO


## The hen is a noise like the others, but this one it follows whatever it was at.
func hear_noise(origin: Vector3, loudness: float, source_tag: StringName) -> void:
	if source_tag == &"bait":
		_form_s = maxf(_form_s, LURED_S)
		if state in [State.CHASE, State.ATTACK]:
			_enter(State.IDLE)
	super(origin, loudness, source_tag)


func _sound(now: State) -> void:
	if now == State.CHASE and _was != State.ATTACK:
		_audio.play_at(&"inspector_whistle", global_position)
	elif _was == State.ATTACK and now != State.STUNNED:
		_audio.play_at(&"seizure_stamp", global_position)
	_was = now
