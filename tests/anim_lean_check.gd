extends "res://tests/anim_secondary_check.gd" # seconds: 5 # green: ^LEAN SUMMARY: [1-9][0-9]* passed, 0 failed
## The body leans into a start, a stop and a turn, goes past upright and settles without
## trembling (issue 81). Read from the bones of the skeleton of the hat and beard suite.
## Run: godot --headless --path . --script res://tests/anim_lean_check.gd


func _run() -> void:
	_build_skeleton()
	_test_start_and_stop()
	_test_turn()
	print("LEAN SUMMARY: %d passed, %d failed" % [_passed, _failures])
	quit(0 if _failures == 0 else 1)


func _test_start_and_stop() -> void:
	var walk: Array[float] = _pitches(0, false)
	var forward: float = -walk.slice(0, 60).min()
	var back: float = walk.slice(60).max()
	print("a walk starts and stops: %.1f degrees to the front, then %.1f to the back" % [forward, back])
	_assert_true(forward > 7.0 and forward <= 12.5, "the body leans to the front when a walk starts")
	_assert_true(back > 7.0 and back <= 12.5, "the body leans back when the walk stops")
	var turns: int = 0
	for frame: int in range(62, 180):
		var way: float = (walk[frame] - walk[frame - 1]) * (walk[frame - 1] - walk[frame - 2])
		turns += 1 if way < 0.0 and absf(walk[frame - 1]) > 0.3 else 0
	print("after the stop the lean turns around %d times, and ends at %.2f degrees" % [turns, walk[179]])
	_assert_true(turns >= 2 and turns <= 4, "the lean goes past upright and settles without trembling")
	_assert_true(absf(walk[179]) < 0.3, "he stands upright 2 s after the stop")
	_assert_true(_pitches(2, false).min() > -4.0, "with something in the hands he leans less")
	_assert_true(_pitches(0, true).min() > -2.0, "on the broom he hardly leans")


func _test_turn() -> void:
	_fresh_modifier()
	var side: float = 0.0
	for frame: int in 60:  # a walk in circles to the left, which speeds up to the left (-X)
		var heading: float = 3.0 * DT * float(frame)
		_skeleton.rotation.y = heading
		_step(Vector3(0.0, 0.0, -5.2).rotated(Vector3.UP, heading), 3.0, true, false)
		side = maxf(side, _lean().y)
	_skeleton.rotation.y = 0.0
	print("a turn to the left: %.1f degrees to the left" % side)
	_assert_true(side > 5.0, "the body leans into a turn")


## A second at the speed of a walk and two standing: in each frame, degrees to the back.
func _pitches(hold_weight: int, seated: bool) -> Array[float]:
	_fresh_modifier()
	var pitches: Array[float] = []
	for frame: int in 180:
		# The player gets from 0 to 5.2 m/s, and back, in a fifth of a second.
		var speed: float = 5.2 * clampf(minf(frame / 12.0, (72.0 - frame) / 12.0), 0.0, 1.0)
		_step(Vector3(0.0, 0.0, -speed), 0.0, true, seated, hold_weight)
		pitches.append(_lean().x)
	return pitches


## Of the chest: x to the back, y to the left.
func _lean() -> Vector2:
	var up: Vector3 = _skeleton.get_bone_global_pose(_skeleton.find_bone("chest")).basis.y
	return Vector2(rad_to_deg(atan2(up.z, up.y)), rad_to_deg(atan2(-up.x, up.y)))
