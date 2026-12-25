extends BroomGamesCheck
## Three players: one pulls another up from a tumble. That one falls into the pit with a
## crate and comes back on the broom for the group's money. Then the other two fly there
## and hoist the same one for free.
## Intent: docs/PROGRESS.md M2.9 "quem cai abre chapeu-paraquedas (6s), pode pingar e
## ser icado pelo guincho de graca, ou reaparece na vassoura em 8s pagando o resgate do
## ciclo com o item segurado caindo no mundo a -20% de integridade; aliado puxa o caido
## cortando o tombo pela metade; tudo host-autoridade", with the numbers of
## docs/CONTRACTS.md 4.4 and 7.6.
## Run: godot --headless --path . --script res://tests/rescue_sync_check.gd

const FALLER: int = 2
const NOBODY: int = -1
## Straight ahead to the east is the pit, without the post of its sign in the way.
const BY_THE_PIT: Vector3 = Vector3(9.0, 0.0, 16.2)
## Where that walk into it ends, from above.
const OVER_THE_PIT: Vector3 = Vector3(14.0, 5.0, 16.2)
## Straight north of the crate: a tumble throws the hat and the beard to the sides, and
## one that rolls up to the crate is nearer to the hands than the crate is.
const TUMBLE_SPOT: Vector3 = Vector3(0.0, 0.1, -2.0)
const FIRST_RESCUE: int = 60
const TUMBLE_SEC: float = 1.2

var _fell_at: int = 0


func _play() -> void:
	await _enter_with(3)
	await _a_changed_game_changes_nothing()
	await _a_friend_halves_the_tumble()
	await _the_hat_opens()
	await _the_call_is_heard()
	await _the_rescue_is_paid()
	await _friends_hoist_for_free()
	await _close_room()
	_finish("RESCUE SYNC")


func _a_changed_game_changes_nothing() -> void:
	_probe.cheat_at_rescue.rpc_id(_net.peer_at(OPERATOR), _net.peer_at(FALLER))
	await _wait(0.5)
	_equal([_probe.all_show("falls"), _probe.all_show("denied")], [_everywhere(_falls(RescueSync.Fall.NONE)), _everywhere("")],
			"forged messages make nobody fall, call or stand up")


func _a_friend_halves_the_tumble() -> void:
	_probe.stand_at.rpc_id(_net.peer_at(OPERATOR), TUMBLE_SPOT + Vector3.BACK * 9.0)
	await _stand(TUMBLE_SPOT + Vector3(-2.0, 0.0, 9.0))
	await _stand(TUMBLE_SPOT)
	var alone: float = await _seconds_down(func() -> void:
		_probe.cheat_at_rescue.rpc_id(_net.peer_at(OPERATOR), _net.peer_at(FALLER)))
	_equal(alone > TUMBLE_SEC - 0.05, true, "nobody helps from 9 m away (%.2f s down)" % alone)
	_probe.stand_at.rpc_id(_net.peer_at(OPERATOR), TUMBLE_SPOT + Vector3.BACK * 1.5)
	await _wait(0.5)
	var helped: float = await _seconds_down(func() -> void:
		await _tap(OPERATOR, KEY_E)
		_tap(OPERATOR, KEY_E))
	_equal([helped > TUMBLE_SEC * 0.5 - 0.05, helped < TUMBLE_SEC * 0.85], [true, true],
			"a friend beside it halves what is left, once (%.2f s down)" % helped)


func _the_hat_opens() -> void:
	await _take_the_crate()
	await _fall_into_the_pit()
	_fell_at = Time.get_ticks_msec()
	await _all_show("falls", _falls(RescueSync.Fall.GLIDING), "every game sees who fell")
	await _all_show("open_hats", [FALLER], "with the hat open")
	await _shows(FALLER, "prompt", "resgate em")


func _the_call_is_heard() -> void:
	_tap(FALLER, KEY_V)
	for friend: int in [PILOT, OPERATOR]:
		await _shows(friend, "denied", "Aprendiz 3 está chamando")


func _the_rescue_is_paid() -> void:
	await _all_show("falls", _falls(RescueSync.Fall.LOST), "after a while the hat gives way")
	var fell_m: float = -_probe.place(FALLER).y
	_equal([fell_m > 3.0, fell_m < 8.0], [true, true], "it came down slowly (%.1f m)" % fell_m)
	await _all_show("seats", [FALLER, NOBODY, NOBODY], "then the wizard is on the broom in every game")
	var seconds: float = (Time.get_ticks_msec() - _fell_at) / 1000.0
	_equal([seconds > 7.5, seconds < 9.0], [true, true], "8 s after falling (%.1f s)" % seconds)
	_equal(_balance(), -FIRST_RESCUE, "for what the first cycle asks, although the group had nothing")
	await _all_show("integrity", [80, 100, 100], "the crate lost a fifth of its worth in every game")
	_equal(_probe.all_show("holders"), _everywhere([NOBODY, NOBODY, NOBODY]), "and stayed behind")
	await _all_show("open_hats", [], "the hat is a hat again")


func _friends_hoist_for_free() -> void:
	await _tap(FALLER, KEY_E)
	await _all_show("seats", [NOBODY, NOBODY, NOBODY], "it gets off at once")
	await _wait(0.3)
	_equal([_probe.all_show("falls"), _balance()], [_everywhere(_falls(RescueSync.Fall.NONE)), -FIRST_RESCUE],
			"and what its game sent from down there does not charge a second rescue")
	await _comes_to_rest(_probe.crate(WinchProbe.PAD))
	await _stand(BY_THE_PIT)
	await _take_the_crate()
	for slot: int in [PILOT, OPERATOR]:
		await _walk_aboard(slot)
		await _until(func() -> bool: return _probe.shown_by(0, "seats")[slot] == slot)
	await _take_off()
	await _fly_to(OVER_THE_PIT)
	await _tap(PILOT, KEY_SPACE)
	_tap(OPERATOR, KEY_R)
	await _all_show("seats", [PILOT, NOBODY, OPERATOR], "hovering, one of the two takes the seat of the winch")
	await _until(func() -> bool: return not _probe.shown_by(OPERATOR, "sliding"))
	await _fall_into_the_pit()
	await _all_show("open_hats", [FALLER], "falling again under the broom")
	for time: int in 2:  # off, and on again right above the one who falls
		await _tap(PILOT, KEY_SPACE)
	await _until(func() -> bool: return _probe.shown_by(OPERATOR, "aims"))
	_probe.click.rpc_id(_net.peer_at(OPERATOR))
	await _all_show("hook", Winch.State.CAUGHT, "the hook has the hat in every game")
	await _all_show("seats", [PILOT, FALLER, OPERATOR], "and lifts the wizard aboard, in flight")
	_equal(_balance(), -FIRST_RESCUE, "for nothing")
	await _all_show("basket", [WinchProbe.PAD], "with the crate, now in the basket")
	_equal(_probe.all_show("integrity"), _everywhere([80, 100, 100]), "as whole as before")
	await _all_show("falls", _falls(RescueSync.Fall.NONE), "nobody is falling any more")


## How long the next tumble of the one who falls lasts on its own screen, while the
## others do that.
func _seconds_down(meanwhile: Callable) -> float:
	var since: int = Time.get_ticks_msec()
	_probe.tumble.rpc_id(_net.peer_at(FALLER))
	await _until(func() -> bool: return _probe.count(FALLER, "tumbled", true) == 3)
	meanwhile.call()
	await _until(func() -> bool: return not _probe.shown(FALLER, FALLER)["tumbled"])
	return (Time.get_ticks_msec() - since) / 1000.0


func _take_the_crate() -> void:
	await _stand(_probe.crate(WinchProbe.PAD).global_position + Vector3(-1.5, -0.4, 0.8))
	await _tap(FALLER, KEY_E)
	await _all_show("holders", [FALLER, NOBODY, NOBODY], "the third one has the crate in hands")


## A second without moving first: the host lets nobody go more than 12 m at once.
func _stand(there: Vector3) -> void:
	await _wait(1.0)
	_probe.stand_at.rpc_id(_net.peer_at(FALLER), there)
	await _until(func() -> bool: return _probe.place(FALLER).distance_to(there) < 0.5)


func _fall_into_the_pit() -> void:
	await _stand(BY_THE_PIT)
	_press(FALLER, KEY_D, true)
	await _until(func() -> bool: return _probe.place(FALLER).y < -0.5)
	_press(FALLER, KEY_D, false)


## Nobody falls but the one who does.
func _falls(fall: RescueSync.Fall) -> Array:
	return [RescueSync.Fall.NONE, RescueSync.Fall.NONE, fall, RescueSync.Fall.NONE]


func _everywhere(value: Variant) -> Array:
	return _probe.players().map(func(_slot: int) -> Variant: return value)


func _balance() -> int:
	return (root.get_node(^"EconomyManager") as EconomyManagerNode).balance
