extends BookGamesCheck # seconds: 66 # green: ^GRIMOIRE SUMMARY: [1-9][0-9]* passed, 0 failed
## Two players and then a third with the night's grimoire: they read the contract and the
## book, copy spells from the altars, and let the book fall three times.
## Intent: docs/PROGRESS.md M2.4 "transcrição canaliza 3s com luz/som, 1 por altar por
## noite (altar apaga), leitura diegética sem pausar e sem menu em tela cheia; Grimório
## caído flutua 60s com farol", M4.2a "altar apaga visualmente após uso", M2.7d
## "canalização de 3s do altar com VFX", M2.6 for the basket's prompt, docs/GDD.md 3.3 for
## what a copy is worth and who may rescue the book, 6.3 for the hat that losing it can
## earn, and docs/CONTRACTS.md 7 for the night, the coins and the quota that every game
## hears from the host, whoever enters later too.
## Run: godot --headless --path . --script res://tests/grimoire_check.gd

const READER: int = 1
const LATE: int = 2
## Under the yard's floor: over the pit, a broom that stays on its pad would only swing the
## book into the wall.
const UNDER_THE_YARD: Vector3 = Vector3(6.0, -11.0, 15.0)
const NORTH_OF_THE_PIT: Vector3 = Vector3(12.5, 0.1, 7.0)


func _play() -> void:
	await _enter_with(2)
	await _the_contract_says_what_the_host_knows()
	await _reading_stops_nobody()
	await _a_copy_takes_three_seconds_beside_the_altar()
	await _an_altar_gives_one_copy_a_night()
	await _who_enters_later_finds_all_of_it()
	await _a_changed_game_writes_nothing()
	await _a_fallen_book_floats_until_somebody_has_it()
	await _the_winch_rescues_it_too()
	await _after_a_minute_it_is_lost_until_the_next_night()
	await _the_basket_says_that_it_holds_the_book()
	await _losing_it_on_the_first_night_earns_the_bucket()
	await _close_room()
	_finish("GRIMOIRE")


## GDD 6.2 for the second cycle: quota 1500 and fee 100 for two players.
func _the_contract_says_what_the_host_knows() -> void:
	_game.start_night(2, 1)
	_economy.balance = 340
	_press(READER, KEY_G, true)
	await _all_show("contracts", {READER: ["Noite 1 de 3 · Ciclo 2", "1500\n340\n-100", "Faltam 1260"]},
			"the guest unrolls the contract, and every game shows it with the host's numbers")
	_economy.balance = 1700
	await _all_show("contracts", {READER: ["Noite 1 de 3 · Ciclo 2", "1500\n1700\n-100", ""]},
			"new coins are on it at once, and the quota is covered")
	_press(READER, KEY_G, false)
	await _all_show("contracts", {}, "let go of the key, it rolls up")
	_press_pad(READER, JOY_BUTTON_BACK, true)
	await _until(func() -> bool: return _probe.all_show("contracts").all(func(held: Dictionary) -> bool:
		return held.has(READER)))
	_equal(_probe.all_show("contracts").map(func(held: Dictionary) -> Array: return held.keys()),
			[[READER], [READER]], "Back of a gamepad unrolls it too")
	_press_pad(READER, JOY_BUTTON_BACK, false)
	await _all_show("contracts", {}, "and rolls it up")


func _reading_stops_nobody() -> void:
	await _take_from(READER, _pedestal() + Vector3(0.0, 0.1, 2.5))
	await _held_by(READER, "the guest takes the book from its stand")
	await _all_show("page", "Em branco", "and it is blank")
	_press_pad(READER, JOY_BUTTON_Y, true)
	await _all_show("readers", [READER], "Y of a gamepad opens it in every game")
	_press_pad(READER, JOY_BUTTON_Y, false)
	await _all_show("readers", [], "and closes it")
	_press(READER, KEY_TAB, true)
	await _all_show("readers", [READER], "so does Tab")
	var before: Array = _places_of(READER)
	_press(READER, KEY_S, true)
	await _wait(1.0)
	_press(READER, KEY_S, false)
	var after: Array = _places_of(READER)
	_equal(range(2).map(func(game: int) -> bool: return after[game].distance_to(before[game]) > 1.0),
			_in_each_game(true), "who reads still walks, in every game")
	_equal([_probe.all_show("readers"), _probe.all_show("paused")],
			[_in_each_game([READER]), _in_each_game(false)], "with the book open and no game paused")
	_press(READER, KEY_TAB, false)
	await _all_show("readers", [], "closed again")


func _a_copy_takes_three_seconds_beside_the_altar() -> void:
	_put_beside_altar(READER, 0)
	await _all_show("altars", _by_altar({0: COPYING}, LIT), "held beside an altar, the book copies")
	await _all_show("channels", _by_altar({0: "light energy sound"}, ""),
			"with light, energy that climbs and sound in every game")
	await _wait(1.5)
	_put(READER, _altar(0) + Vector3(0.0, 0.1, 7.0))
	await _all_show("altars", _by_altar({}, LIT), "whoever walks away stops it")
	await _all_show("page", "Em branco", "and nothing was written")
	_put_beside_altar(READER, 0)
	await _until(func() -> bool: return _state_of(0) == COPYING)
	var start: int = Engine.get_physics_frames()
	await _until(func() -> bool: return _state_of(0) == DARK)
	var seconds: float = float(Engine.get_physics_frames() - start) / Engine.physics_ticks_per_second
	_equal(absf(seconds - 3.0) < 0.1, true, "back there it takes the whole 3 s (%.2f)" % seconds)
	await _all_show("altars", _by_altar({0: DARK}, LIT), "and that altar goes dark in every game")
	await _all_show("channels", _by_altar({}, ""), "still and silent")
	await _all_show("crystals", _by_altar({0: BookProbe.SPENT}, BookProbe.WHOLE), "its crystal broken and its runes out")
	await _all_show("page", "Troca de Lugar\n1 carga · 70 moedas", "the spell is in the book")


func _an_altar_gives_one_copy_a_night() -> void:
	await _wait(3.5)
	_equal([_probe.all_show("altars"), _probe.all_show("page")],
			[_in_each_game(_by_altar({0: DARK}, LIT)), _in_each_game("Troca de Lugar\n1 carga · 70 moedas")],
			"beside a dark altar nothing more is copied")
	_put_beside_altar(READER, 3)
	await _all_show("page", "Troca de Lugar\n2 cargas · 112 moedas",
			"another altar of the same spell gives a second charge, worth 60 %")
	await _all_show("altars", _by_altar({0: DARK, 3: DARK}, LIT), "and goes dark too")


## Before the first night's trip the quota follows the group: 1850 for three (GDD 6.2).
func _who_enters_later_finds_all_of_it() -> void:
	await _enter_with(3)
	await _all_show("altars", _by_altar({0: DARK, 3: DARK}, LIT), "who enters later finds the same altars dark")
	await _all_show("crystals", _by_altar({0: BookProbe.SPENT, 3: BookProbe.SPENT}, BookProbe.WHOLE), "and spent")
	await _all_show("page", "Troca de Lugar\n2 cargas · 112 moedas", "and the same book")
	_press(LATE, KEY_G, true)
	await _all_show("contracts", {LATE: ["Noite 1 de 3 · Ciclo 2", "1850\n1700\n-100", "Faltam 250"]},
			"and the same contract, with the quota of three")
	_press(LATE, KEY_G, false)
	await _all_show("contracts", {}, "rolled up")


func _a_changed_game_writes_nothing() -> void:
	(_probe as BookProbe).cheat_at_book.rpc_id(_net.peer_at(LATE), _net.peer_at(READER))
	await _wait(0.6)
	_equal([_probe.all_show("page"), _probe.all_show("book_there")],
			[_in_each_game("Troca de Lugar\n2 cargas · 112 moedas"), _in_each_game(true)],
			"forged messages write nothing in the book")
	_equal([_economy.balance, _economy.quota, _game.night], [1700, 1850, 1], "nor in the purse")


func _a_fallen_book_floats_until_somebody_has_it() -> void:
	await _all_show("clock", "", "in hands it needs no rescue")
	_put(READER, OVER_THE_PIT)
	for fall: RescueSync.Fall in [RescueSync.Fall.GLIDING, RescueSync.Fall.LOST]:
		await _until(func() -> bool: return _probe.each_shows("falls", _falls(READER, fall)))
	_equal(_probe.all_show("falls"), _in_each_game(_falls(READER, RescueSync.Fall.LOST)), "who carries it falls")
	await _floats("and leaves it on its balloon in every game, with a minute on the clock")
	await _held_by(NOBODY, "in nobody's hands")
	await _take_from(LATE, NORTH_OF_THE_PIT)
	await _held_by(LATE, "someone at the edge takes it")
	await _all_show("clock", "", "and it is safe")
	await _all_show("page", "Troca de Lugar\n2 cargas · 112 moedas", "with all that was in it")


func _the_winch_rescues_it_too() -> void:
	await _tap(LATE, KEY_E)
	await _held_by(NOBODY, "put down again")
	_drop(UNDER_THE_YARD)
	await _floats("it falls again, for another minute")
	var eye: Vector3 = Winch.eye_of(_probe.wizard())
	_probe.broom().get_winch().use(eye, (_book() - eye).normalized())
	await _all_show("hook", Winch.State.CAUGHT, "the hook gets there from the broom's pad")
	await _all_show("clock", "", "and that is a rescue")
	_probe.broom().get_winch().use(eye, Vector3.DOWN)


func _after_a_minute_it_is_lost_until_the_next_night() -> void:
	_drop(UNDER_THE_PIT)
	await _floats("it falls a third time")
	_let_55_seconds_go_by()
	_equal(_probe.all_show("book_there"), _in_each_game(true), "55 s later it is still there")
	await _all_show("book_there", false, "after the minute no game has it any more")
	await _all_show("altars", _by_altar({0: DARK, 3: DARK}, LIT), "and its altars stay dark")
	_game.start_night(2, 2)
	await _all_show("book_there", true, "the next night there is a book again")
	await _all_show("page", "Em branco", "a blank one")
	await _all_show("altars", _by_altar({}, LIT), "and every altar is lit")
	await _all_show("crystals", _by_altar({}, BookProbe.WHOLE), "with its crystal whole")
	_equal(_book().distance_to(_pedestal() + Vector3.UP) < 0.3, true, "it waits on its stand by the broom")


## M2.6 corrects a prompt that called whatever was in there a box.
func _the_basket_says_that_it_holds_the_book() -> void:
	var broom: Broom = _probe.broom()
	broom.get_cargo().deposit(_probe.crate(WinchProbe.BOOK), broom.global_position)
	_put(LATE, broom.to_global(Vector3(-1.7, -0.6, 0.0)))
	await _shows(LATE, "prompt", "[E] Embarcar · [F] Tirar Grimório do cesto")
	broom.get_cargo().retrieve()


## GDD 6.3, the hat for "Perder o Grimório na primeira noite".
func _losing_it_on_the_first_night_earns_the_bucket() -> void:
	_equal(_probe.all_show("unlocked"), _in_each_game([]), "on any other night a lost book earns nothing")
	_game.start_night(1, 1)
	await _all_show("altars", _by_altar({}, LIT), "on the very first night")
	_drop(UNDER_THE_PIT)
	await _floats("it falls")
	_let_55_seconds_go_by()
	await _all_show("unlocked", [&"leaky_bucket"], "and once it is lost, every game has the bucket")
	await _shows(LATE, "denied", "Conquista: Balde furado")


func _let_55_seconds_go_by() -> void:
	(current_scene.get_node(^"GrimoireSync") as GrimoireSync)._physics_process(55.0)


## What every altar shows, however many the island has: these and, on the others, rest.
func _by_altar(shown: Dictionary[int, Variant], rest: Variant) -> Array:
	return range(_altars.size()).map(func(altar: int) -> Variant: return shown.get(altar, rest))


func _places_of(slot: int) -> Array:
	return _probe.players().map(func(viewer: int) -> Vector3: return _probe.shown(viewer, slot)["at"])
