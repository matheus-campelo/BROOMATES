extends SceneTree # seconds: 22 # green: ^WOBBLE SUMMARY: [1-9][0-9]* passed, 0 failed
## The wizard moves loosely (issue 81): his arms hang and bend, he tips over the foot he
## stands on, bounces with each step and throws his hands up in the air, in moves that are
## large and never tremble. Played with the real controls, read from the pose that is drawn.
## Run: godot --headless --path . --script res://tests/anim_wobble_check.gd

const WORLD: String = "res://scenes/main/game_world.tscn"
## The clear end of the arena, with 20 m of floor to the right.
const START: Vector3 = Vector3(-14.0, 0.05, -5.0)
## Toe and heel of the boots of the model, in metres from its middle.
const BOOT_ENDS: Array[float] = [-0.27, 0.11]
const SETTLE_SEC: float = 1.0
const RECORD_SEC: float = 1.2

var _passed: int = 0
var _failures: int = 0
var _wizard: WizardPlayer
var _visual: WizardVisual
var _skeleton: Skeleton3D
var _shots: Array[Shot] = []


## One drawn frame: angles in degrees, places in metres from the feet of the wizard.
class Shot:
	var phase: float
	var arm: float  # the arm that is further from the body
	var elbow: Vector2  # the least and the most bent one
	var hips_roll: float  # > 0: to his left
	var chest_roll: float
	var head_x: float
	var hands_up: float  # the lower hand, from the shoulders
	var low_foot: Vector3  # the foot on the floor
	var height: float  # of the model, 1 at rest


## Last on the skeleton: it sees the pose that is drawn.
class Witness extends SkeletonModifier3D:
	signal posed
	func _process_modification() -> void:
		posed.emit()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	SettingsFile.path = "user://anim_wobble_check.cfg"
	Engine.max_fps = 60
	change_scene_to_file(WORLD)
	while current_scene == null or current_scene.scene_file_path != WORLD:
		await process_frame
	_wizard = current_scene.get_node(^"WizardPlayer") as WizardPlayer
	_visual = _wizard.get_node(^"VisualRoot") as WizardVisual
	_skeleton = _visual.get_skeleton()
	var witness: Witness = Witness.new()
	witness.posed.connect(_shoot)
	_skeleton.add_child(witness)
	_check_arms("stands", await _record([]), 30.0)
	var walk: Array[Shot] = await _record([&"move_right"])
	_check_arms("walks", walk, 60.0)
	_check_steps("walks", walk)
	var run: Array[Shot] = await _record([&"move_right", &"sprint"])
	_check_arms("runs", run, 75.0)
	_check_steps("runs", run)
	await _wait(SETTLE_SEC)
	_check(is_equal_approx(_shots.back().height, 1.0), "he has his own height again when he stands")
	await _check_hands_up()
	await _check_heavy_walk()
	print("WOBBLE SUMMARY: %d passed, %d failed" % [_passed, _failures])
	quit(0 if _failures == 0 else 1)


func _check_arms(what: String, shots: Array[Shot], bent: float) -> void:
	var arms: Array = shots.map(func(shot: Shot) -> float: return shot.arm)
	var least: float = shots.map(func(shot: Shot) -> float: return shot.elbow.x).min()
	var most: float = shots.map(func(shot: Shot) -> float: return shot.elbow.y).max()
	print("%s: an arm %.0f to %.0f degrees from the body, elbows bent %.0f to %.0f"
		% [what, arms.min(), arms.max(), least, most])
	_check(arms.min() < 25.0, "when he %s his arms hang" % what)
	_check(least > 20.0 and most > bent and most < 115.0, "when he %s his elbows bend" % what)


func _check_steps(what: String, shots: Array[Shot]) -> void:
	var rolls: Array = shots.map(func(shot: Shot) -> float: return shot.hips_roll)
	var heights: Array = shots.map(func(shot: Shot) -> float: return shot.height)
	var over: Array[Shot] = shots.filter(func(shot: Shot) -> bool: return absf(shot.hips_roll) > 4.0)
	var over_the_foot: int = over.filter(
		func(shot: Shot) -> bool: return (shot.hips_roll > 0.0) == (shot.low_foot.x < 0.0)).size()
	var way_on_floor: float = 0.0
	var way_back: float = 0.0
	var cycles: float = 0.0
	var turns: int = 0
	var edge: float = shots[0].head_x
	var way: float = 0.0
	for at: int in range(1, shots.size()):
		cycles += angle_difference(shots[at - 1].phase, shots[at].phase) / TAU
		if (shots[at].low_foot.x < 0.0) == (shots[at - 1].low_foot.x < 0.0):
			var back: float = shots[at].low_foot.z - shots[at - 1].low_foot.z
			way_on_floor += absf(back)
			way_back += maxf(back, 0.0)
		# The head turns around when it comes a centimetre back from its furthest place.
		var moved: float = shots[at].head_x - edge
		if absf(moved) > 0.01 and signf(moved) != way:
			turns += 1 if way != 0.0 else 0
			way = signf(moved)
		if signf(moved) == way:
			edge = shots[at].head_x
	print("%s: the hips tip %.0f to %.0f degrees, over the foot on the floor in %d of %d frames"
		% [what, rolls.min(), rolls.max(), over_the_foot, over.size()])
	_check(rolls.max() > 6.0 and rolls.min() < -6.0 and over_the_foot > 0.9 * over.size(),
		"when he %s he waddles over the foot he stands on" % what)
	print("%s: %.0f %% of the way of the foot on the floor is to the back" % [what, 100.0 * way_back / way_on_floor])
	_check(way_back > 0.75 * way_on_floor, "when he %s the foot on the floor goes back" % what)
	print("%s: the head turns around %d times in %.1f cycles of two steps" % [what, turns, cycles])
	_check(absf(turns - 2.0 * cycles) <= 1.5, "when he %s his head sways once per step and does not tremble" % what)
	print("%s: %.3f to %.3f of his height" % [what, heights.min(), heights.max()])
	_check(heights.min() < 0.99 and heights.min() > 0.95 and heights.max() > 1.01 and heights.max() < 1.05,
		"when he %s each step bounces a little" % what)


func _check_hands_up() -> void:
	Input.action_press(&"jump")
	await _wait(0.1)
	Input.action_release(&"jump")
	_shots.clear()
	while not _wizard.is_on_floor():
		await process_frame
	var highest: float = _shots.map(func(shot: Shot) -> float: return shot.hands_up).max()
	print("a jump: both hands get %.2f m over the shoulders" % highest)
	_check(highest > 0.1, "in a jump both hands go up")
	await _wait(SETTLE_SEC)


func _check_heavy_walk() -> void:
	var crate: RigidBody3D = current_scene.get_node(^"TestHeavyCrate") as RigidBody3D
	crate.global_position = _wizard.global_position + Vector3(0.0, 1.0, -1.0)
	(_wizard.get_node(^"HandsController") as CarryHands).grab_body(crate)
	await _wait(SETTLE_SEC)
	var shots: Array[Shot] = await _record([&"move_right"])
	var chest: Array = shots.map(func(shot: Shot) -> float: return shot.chest_roll)
	var hips: Array = shots.map(func(shot: Shot) -> float: return shot.hips_roll)
	print("with a crate: the hips tip %.0f to %.0f degrees and the shoulders %.0f to %.0f"
		% [hips.min(), hips.max(), chest.min(), chest.max()])
	_check(hips.max() > 6.0 and hips.min() < -6.0, "with a crate he waddles")
	_check(chest.max() - chest.min() < 6.0, "his shoulders stay level, so the hands stay on the crate")


## The frames of a steady move, after the start of it.
func _record(actions: Array[StringName]) -> Array[Shot]:
	_wizard.global_position = START
	await _wait(SETTLE_SEC)
	for action: StringName in actions:
		Input.action_press(action)
	await _wait(SETTLE_SEC)
	_shots.clear()
	await _wait(RECORD_SEC)
	var shots: Array[Shot] = _shots.duplicate()
	for action: StringName in actions:
		Input.action_release(action)
	return shots


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _shoot() -> void:
	var shot: Shot = Shot.new()
	var chest: Basis = _at("chest").basis
	var elbows: Array[float] = []
	for side: String in ["_r", "_l"]:
		var arm: Vector3 = _at("forearm" + side).origin - _at("upper_arm" + side).origin
		var forearm: Vector3 = _at("hand" + side).origin - _at("forearm" + side).origin
		shot.arm = maxf(shot.arm, rad_to_deg(arm.angle_to(-chest.y)))
		elbows.append(rad_to_deg(arm.angle_to(forearm)))
	shot.elbow = Vector2(elbows.min(), elbows.max())
	shot.phase = _visual.get_animator().gait_phase()
	var hips: Basis = _at("hips").basis
	shot.hips_roll = rad_to_deg(atan2(-hips.y.x, hips.y.y))
	shot.chest_roll = rad_to_deg(atan2(-chest.y.x, chest.y.y))
	shot.head_x = _at("HeadBone").origin.x
	shot.hands_up = minf(_at("hand_r").origin.y - _at("upper_arm_r").origin.y,
		_at("hand_l").origin.y - _at("upper_arm_l").origin.y)
	var right: Transform3D = _at("foot_r")
	var left: Transform3D = _at("foot_l")
	shot.low_foot = right.origin if _sole(right, "foot_r") < _sole(left, "foot_l") else left.origin
	shot.height = (_visual.get_node(^"WizardModel") as Node3D).scale.y
	_shots.append(shot)


## Height of the lower end of a boot.
func _sole(foot: Transform3D, bone: String) -> float:
	var rest: Transform3D = _skeleton.get_bone_global_rest(_skeleton.find_bone(bone))
	var ends: Array[float] = []
	for end: float in BOOT_ENDS:
		ends.append((foot * rest.affine_inverse() * Vector3(rest.origin.x, 0.0, end)).y)
	return ends.min()


func _at(bone: String) -> Transform3D:
	return _skeleton.get_bone_global_pose(_skeleton.find_bone(bone))


func _check(condition: bool, label: String) -> void:
	if condition:
		_passed += 1
	else:
		_failures += 1
	print("%s: %s" % ["PASS" if condition else "FAIL", label])
