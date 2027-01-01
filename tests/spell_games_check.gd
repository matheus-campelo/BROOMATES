@abstract
class_name SpellGamesCheck
extends BookGamesCheck
## Base of the checks that cast the spells in several real games: who casts at what, and
## what each screen says of the charges.

const HOST: int = 0
const CASTER: int = 1
const LATE: int = 2
const NOTHING: String = SpellProbe.NOTHING
const PUSH: String = "Empurrão Telecinético"
const SWAP: String = "Troca de Lugar"
const FLOAT: String = "Levitação Instável"
const MAGNET: String = "Ímã Caótico"
## In the open south of the yard, with nothing in between.
const HERE: Vector3 = Vector3(6.0, 0.05, 17.0)
const THERE: Vector3 = Vector3(6.0, 0.05, 12.0)
const PLACE_M: float = 0.7


func _new_probe() -> WinchProbe:
	return SpellProbe.new()


func _has_left(slot: int, spell: String, charges: int, text: String) -> void:
	var line: String = "%s ×%d" % [spell, charges]
	var prompt: Callable = func() -> String:
		return str(_probe.shown_by(slot, "prompt")).replace(" em você", "")
	await _until(func() -> bool: return line in prompt.call())
	_equal(line if line in prompt.call() else prompt.call(), line, "game %d reads %s: %s" % [slot + 1, line, text])


func _stands_at(slot: int, there: Vector3, text: String) -> void:
	var off_m: Callable = func() -> Array:
		return _probe.players().map(func(viewer: int) -> float:
			return (_probe.shown(viewer, slot).get("at", Vector3.INF) as Vector3).distance_to(there))
	await _until(func() -> bool: return (off_m.call() as Array).max() < PLACE_M)
	_equal((off_m.call() as Array).map(func(metres: float) -> bool: return metres < PLACE_M),
			_in_each_game(true), text)


## From where that wizard already is in its own game.
func _aim_at(slot: int, friend: int) -> void:
	await _wait(0.5)
	_aim(slot, _probe.shown(slot, friend)["at"] + Vector3.UP)
	await _wait(0.1)


func _aim_at_place(slot: int, there: Vector3) -> void:
	await _wait(0.5)
	_aim(slot, there)
	await _wait(0.1)


## Issue 100: check the previous device's hint before the click changes it.
func _cast(spell: String, last_button: String = "Clique direito") -> void:
	await _shows(CASTER, "prompt", "[%s] %s" % [last_button, spell])
	await _click(CASTER)


func _click(slot: int) -> void:
	_probe.right_click.rpc_id(_net.peer_at(slot))
	await _wait(0.2)


func _tap_pad(slot: int, button: JoyButton) -> void:
	_press_pad(slot, button, true)
	await _wait(0.1)
	_press_pad(slot, button, false)


func _jump(slot: int, seconds: float) -> float:
	_press(slot, KEY_SPACE, true)
	var highest: float = await _highest(slot, seconds)
	_press(slot, KEY_SPACE, false)
	return highest


## How far over the yard that wizard gets, as the host sees it.
func _highest(slot: int, seconds: float) -> float:
	var highest: float = 0.0
	for tick: int in roundi(seconds * Engine.physics_ticks_per_second):
		await physics_frame
		highest = maxf(highest, _probe.place(slot).y)
	return highest
