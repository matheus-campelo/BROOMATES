extends BroomGamesCheck
## Two players try the three flights on the same broom, and a third finds them in the air.
## Intent: docs/PROGRESS.md M2.0a "flag alterna tres modos na mesma build", "sem vazar
## input entre estados", "setas coloridas por assento" and "os tres modos jogaveis em
## rede 2P (host-autoridade, interpolacao dentro do gate M1)".
## Run: godot --headless --path . --script res://tests/flight_modes_check.gd

const FRONT: int = 0
const BACK: int = 1
## The arrows, in the order of PullArrows: two of the front seat, then two of the back one.
const FRONT_UP: int = 0
const BACK_UP: int = 2
const BACK_DOWN: int = 2


func _play() -> void:
	await _enter_with(2)
	_tap(FRONT, KEY_E)
	await _all_show("seats", [FRONT, -1], "the host sits in front")
	_tap(BACK, KEY_E)
	await _all_show("seats", [FRONT, BACK], "and the guest behind")
	await _all_show("flight", "VOO 1", "they start with the controls of always")
	await _the_guest_changes_the_flight()
	await _two_diagonals_climb()
	await _nobody_changes_it_in_the_air()
	await _the_split_cardinals()
	await _enter_with(3)
	await _a_third_finds_them_flying()
	await _three_fly_as_always()
	await _close_room()
	_finish("FLIGHT MODES")


## With today's controls neither key does anything in that seat, and each would lift the
## broom in the new flight.
func _the_guest_changes_the_flight() -> void:
	_press(FRONT, KEY_W, true)
	_press(BACK, KEY_D, true)
	await _wait(0.3)
	_tap(BACK, KEY_K)
	await _all_show("flight", "VOO 2", "K of the guest changes the flight in every game")
	await _shows(FRONT, "prompt", "[W/A] sobe à esquerda · [S/D] desce à direita")
	await _shows(BACK, "prompt", "[W/D] sobe à direita · [S/A] desce à esquerda")
	await _wait(1.0)
	_equal([_probe.all_show("anchored"), _probe.all_show("pulled")], [[true, true], [[], []]],
			"what they still hold from before pulls nothing")
	_press(FRONT, KEY_W, false)
	_press(BACK, KEY_D, false)
	await _wait(0.3)


func _two_diagonals_climb() -> void:
	_press(FRONT, KEY_W, true)
	await _all_show("pulled", [FRONT_UP], "every game shows who pulls and where")
	_press(BACK, KEY_W, true)
	await _all_show("pulled", [FRONT_UP, BACK_UP], "and when the other one joins")
	_press(FRONT, KEY_SHIFT, true)
	_press(BACK, KEY_SHIFT, true)
	await _all_show("turbo", true, "together they get the turbo")
	await _flies_smoothly("climbing with the turbo", 1.5)
	for slot: int in [FRONT, BACK]:
		_press(slot, KEY_SHIFT, false)
		_press(slot, KEY_W, false)


func _nobody_changes_it_in_the_air() -> void:
	_tap(BACK, KEY_K)
	await _shows(BACK, "denied", "Pousem para trocar o voo")
	_equal(_probe.all_show("flight"), ["VOO 2", "VOO 2"], "and the flight stays")
	_tap(BACK, KEY_H)
	await _shows(BACK, "denied", "Neste voo a buzina é de quem vai na frente")


func _the_split_cardinals() -> void:
	await _back_to_the_pad()
	_tap(FRONT, KEY_K)
	await _all_show("flight", "VOO 3", "K of the host changes it too")
	_press(FRONT, KEY_W, true)
	await _until(func() -> bool: return _probe.all_show("height").min() > 3.0)
	_equal(_probe.all_show("height").min() > 3.0, true, "the front seat climbs alone")
	_press(BACK, KEY_D, true)
	await _flies_smoothly("climbing in a curve", 1.0)
	_press(BACK, KEY_D, false)


## Up against down, they stand still while the third one comes in.
func _a_third_finds_them_flying() -> void:
	_press(BACK, KEY_S, true)
	await _all_show("flight", "VOO 3", "who comes in later sees how they fly")
	await _all_show("pulled", [FRONT_UP, BACK_DOWN], "and who pulls")


func _three_fly_as_always() -> void:
	_press(FRONT, KEY_W, false)
	_press(BACK, KEY_S, false)
	await _back_to_the_pad()
	await _all_show("seats", [FRONT, BACK, -1], "on the ground there is a seat for the third")
	await _all_show("flight", "VOO 1", "and three fly with the controls of always")
	_tap(FRONT, KEY_K)
	await _shows(FRONT, "denied", "Os outros voos são só para dupla")


func _back_to_the_pad() -> void:
	(current_scene.get_node(^"GreyboxArena") as GreyboxArena).queue_return(_probe.broom())
	await _all_show("anchored", true, "the broom is back on its pad")
