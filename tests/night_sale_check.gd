extends LootGamesCheck # seconds: 52 # green: ^NIGHT SALE SUMMARY: [1-9][0-9]* passed, 0 failed
## Two players and then a third sell what they brought home, for three nights and one
## more: they lose coins to a bad fall, choose the page to keep, get their stamps, buy a
## broom, pay the quota and at last miss one.
## Intent: docs/PROGRESS.md M2.6 "dano por impacto >4 m/s, venda com sinergia (com escolha
## de cópia na Página Arrancada e custo na Balança), compra de upgrade de vassoura,
## carimbos burocráticos de fim de noite no Contrato e entrada no Ciclo 2 sem ajuda do
## dev", scrap of 15 to 45 (docs/GDD.md 3.3), the brooms of 3.2, the stamps of 3.6, the
## quotas of 6.2, and docs/CONTRACTS.md 7 for a host that decides.
## Run: godot --headless --path . --script res://tests/night_sale_check.gd

const HOST: int = 0
const SELLER: int = 1
const LATE: int = 2
## The same every night, so that the coins below are known.
const SCRAP: Array[StringName] = [&"expired_can", &"broken_part", &"broken_part", &"car_battery",
		&"car_battery", &"bottle_crate", &"bottle_crate"]
const WHOLE: Array = [15, 25, 25, 35, 35, 45, 45]
const CAN: int = 0
const BOTTLES: int = 5
const APPRENTICE: Array = [&"apprentice_broom", "apprentice_kit.tscn"]
const REINFORCED: Array = [&"reinforced_broom", "reinforced_kit.tscn"]
## In the open south of the yard, and where the crate is once it lies there.
const YARD: Vector3 = Vector3(6.0, 0.05, 14.0)
const LYING: Vector3 = YARD + Vector3(0.0, 0.25, 0.0)

var _sale: SaleProbe
## What the crate of bottles is worth once it fell.
var _chipped: int = 0


func _new_probe() -> WinchProbe:
	_sale = SaleProbe.new()
	return _sale


func _play() -> void:
	await _enter_with(2)
	_lay_out(SCRAP)
	await _the_loot_waits_on_the_island()
	await _a_fall_costs_coins()
	await _the_counter_is_shut_until_they_come_back()
	await _each_page_shows_what_it_costs()
	await _the_second_press_closes_the_night()
	await _the_stamps_are_on_the_back_of_the_contract()
	await _a_broom_takes_coins_and_two_presses()
	await _the_quota_opens_the_second_cycle()
	await _a_changed_game_sells_nothing()
	await _without_the_quota_the_broom_goes()
	await _close_room()
	_finish("NIGHT SALE")


func _the_loot_waits_on_the_island() -> void:
	await _all_show("loot", _and_the_rest(WHOLE, 0), "scrap is worth 15 to 45 coins in every game")
	await _until(_is_laid_out)
	_equal(_is_laid_out(), true, "each piece at a place of its own on the island")


## GDD 3.3: more than 4 m/s, which is a fall of 0.82 m. Hands hold a can higher than that.
## The can lands about 4 m into the walk, which ends before that: whoever walks on into it
## kicks it at more than 4 m/s.
func _a_fall_costs_coins() -> void:
	await _take(SELLER, CAN, YARD, "Arremessar")
	_start_walk(SELLER, YARD + Vector3(0.0, 0.0, -3.5), 1.0, 1.0)
	await _until(func() -> bool: return _probe.place(SELLER).z < YARD.z - 1.0)
	await _tap(SELLER, KEY_E)
	await _end_of_walk(SELLER)
	await _comes_to_rest(_loot[CAN])
	_equal([_loot[CAN].holder, _probe.all_show("loot")], [0, _in_each_game(_and_the_rest(WHOLE, 0))],
			"a can put down on the way loses nothing")
	await _take(SELLER, BOTTLES, YARD + Vector3(0.0, 0.0, 1.3), "Arremessar")
	await _tap(SELLER, KEY_E)
	await _shows(SELLER, "prompt", "[E] Pegar Engradado")
	_lay(BOTTLES, LYING + Vector3.UP * 0.7)
	await _wait(1.0)
	_equal([_probe.all_show("loot"), _probe.all_show("losses")],
			[_in_each_game(_and_the_rest(WHOLE, 0)), _in_each_game([])],
			"put down, or fallen from 0.7 m, it is as good as new")
	_lay(BOTTLES, LYING + Vector3.UP * 1.4)
	await _until(func() -> bool: return _loot[BOTTLES].worth() < WHOLE[BOTTLES])
	await _wait(1.0)
	_chipped = _loot[BOTTLES].worth()
	_equal([_chipped > 0 and _chipped < 45, _worth_shown()], [true, _in_each_game(_chipped)],
			"from 1.4 m it breaks a little, the same in every game (%d)" % _chipped)
	_equal(_probe.all_show("losses").map(func(coins: Array) -> int: return coins.reduce(
			func(sum: int, lost: int) -> int: return sum + lost, 0)), _in_each_game(45 - _chipped),
			"and each says how many coins that was")
	_equal(_probe.all_show("looks").map(func(looks: Array) -> Array: return [looks[CAN], looks[BOTTLES]]),
			_in_each_game([["Whole"], ["Worn"]]), "and draws the crate worn, and the can as new")


func _worth_shown() -> Array:
	return _probe.all_show("loot").map(func(worth: Array) -> int: return worth[BOTTLES])


func _the_counter_is_shut_until_they_come_back() -> void:
	await _put_at(SELLER, _sale.desk().sale_point)
	await _shows(SELLER, "prompt", "A Guilda compra quando vocês voltam da ilha")
	await _press_twice(SELLER)
	_equal([_game.phase, _game.night], [GameManagerNode.PREPARATION, 1], "nothing is sold before the trip")


## GDD 3.3: a push, a levitation and the second copy of the push, 300 coins as a pure
## edition of 1.65. Without either first copy the book has 112 left, and without the
## second push 140.
func _each_page_shows_what_it_costs() -> void:
	_probe.tumble.rpc_id(_net.peer_at(HOST))
	_game.depart()
	await _take_from(SELLER, _pedestal() + Vector3(0.0, 0.1, 2.5))
	for altar: int in [1, 2, 4]:
		_put_beside_altar(SELLER, altar)
		await _until(func() -> bool: return _state_of(altar) == DARK)
	_game.come_home()
	await _all_show("objective", "Fechem a venda no balcão da Guilda", "home again, there is a sale to close")
	for index: int in [CAN, BOTTLES]:
		_lay(index, _sale.desk().sale_point.global_position + Vector3(1.0 + index * 0.3, -0.8, -1.5))
	await _put_at(SELLER, _sale.desk().page_point)
	await _screen_says("sale_screen", "%d | Grimório ×1,65 + Sucata | 300 + %d | Faltam %d para a cota" % [
			315 + _chipped, 15 + _chipped, 585 - _chipped], "the scale has the book and the scrap that came home")
	await _screen_says("page_screen", "NENHUMA | Livro inteiro | 300 | uma pode ficar com vocês",
			"and nobody chose a page yet")
	await _shows(SELLER, "prompt", "[E] Escolher a página")
	for page: String in [
			"Empurrão Telecinético | Custa (1ª cópia) + Livro sem ela | 188 + 112 | +1 carga em toda noite",
			"Levitação Instável | Custa + Livro sem ela | 188 + 112 | +1 carga em toda noite",
			"Empurrão Telecinético | Custa (2ª cópia) + Livro sem ela | 160 + 140 | +1 carga em toda noite"]:
		await _tap(SELLER, KEY_E)
		await _screen_says("page_screen", page, "the cost is there before anybody confirms")


func _the_second_press_closes_the_night() -> void:
	var total: int = 155 + _chipped
	await _put_at(SELLER, _sale.desk().sale_point)
	await _shows(SELLER, "prompt", "[E] Fechar a venda e a noite · %d moedas" % total)
	await _tap(SELLER, KEY_E)
	await _shows(SELLER, "prompt", "[E] de novo carimba: %d moedas, sem volta" % total)
	_equal([_game.phase, _economy.balance], [GameManagerNode.SETTLEMENT, 0], "the first press sells nothing")
	await _tap(SELLER, KEY_E)
	await _all_show("coins", total, "the second one sells, whoever presses it")
	await _screen_says("sale_screen", "VENDIDO", "and the stamp comes down")
	await _screen_says("page_screen", "GUARDADA", "on the page that stays too")
	_equal([_game.phase, _game.cycle, _game.night], [GameManagerNode.PREPARATION, 1, 2], "it is the second night")
	_equal([_economy.pages, _economy.equipped], [{&"telekinetic_push": 1}, [&"telekinetic_push"]],
			"with the page, ready for it")
	await _all_show("page", "Em branco", "the next book is blank")
	await _every_game_has_them_whole("and there is new loot, whole")
	_lay_out(SCRAP)
	await _until(_is_laid_out)
	_equal(_is_laid_out(), true, "back on the island, the sold pieces too")


## GDD 3.6. The guest had the bottles in hands last, and the host lost hat and beard.
func _the_stamps_are_on_the_back_of_the_contract() -> void:
	await _shows(HOST, "prompt", "Carimbos da noite no verso do Contrato")
	_press(HOST, KEY_G, true)
	await _all_show("stamps", ["MÃO DE ALFACE · Aprendiz 2: −%d em pancadas" % (45 - _chipped),
			"CALVO DE GUERRA · Aprendiz 1: chapéu ou barba ×2"], "every game reads who earned what")
	_press(HOST, KEY_G, false)
	await _all_show("contracts", {}, "rolled up")


## GDD 3.2: 500 coins and three places in the basket.
func _a_broom_takes_coins_and_two_presses() -> void:
	await _put_at(SELLER, (_sale.stands()[0] as BroomStand).point)
	await _shows(SELLER, "prompt", "Faltam %d moedas para a Vassoura Reforçada" % (345 - _chipped))
	await _press_twice(SELLER)
	_equal(_probe.all_show("flown"), _in_each_game(APPRENTICE), "without the coins nothing happens")
	_economy.balance = 620
	await _shows(SELLER, "prompt", "[E] Comprar a Vassoura Reforçada · 500 moedas")
	await _tap(SELLER, KEY_E)
	await _shows(SELLER, "prompt", "[E] de novo compra: sobram 120, a cota pede 900")
	await _tap(SELLER, KEY_E)
	await _all_show("flown", REINFORCED, "every game has the new broom on its pad")
	await _all_show("coins", 120, "for its price")
	await _all_show("stands", ["DE VOCÊS", "", ""], "and the stand says whose it is")
	await _press_twice(SELLER)
	_equal([_economy.balance, _economy.broom_id], [120, &"reinforced_broom"], "nobody pays for it twice")
	var cargo: BroomCargo = _probe.broom().get_cargo()
	_equal(range(4).map(func(index: int) -> bool:
		return cargo.deposit(_loot[index], _probe.broom().global_position)), [true, true, true, false],
			"its basket takes three")


## GDD 6.2: 900 for the two who left, 1850 for the three of the next cycle.
func _the_quota_opens_the_second_cycle() -> void:
	_come_back()
	await _put_at(HOST, _sale.desk().sale_point)
	await _shows(HOST, "prompt", "[E] Fechar a venda e a noite · 65 moedas")
	for time: int in 2:
		_press_pad(HOST, JOY_BUTTON_X, true)
		await _wait(0.1)
		_press_pad(HOST, JOY_BUTTON_X, false)
		await _wait(0.2)
	await _all_show("coins", 185, "what is in the basket at the pier is sold too, with X of a gamepad")
	_economy.balance = 1000
	_come_back()
	await _enter_with(3)
	await _all_show("flown", REINFORCED, "who enters later finds the broom")
	await _shows(LATE, "objective", "Fechem a venda no balcão da Guilda")
	await _put_at(LATE, _sale.desk().sale_point)
	await _press_twice(LATE)
	await _screen_says("sale_screen", "COTA PAGA", "and closes the third night")
	await _shows(SELLER, "denied", "Cota paga! Ciclo 2: a nova cota é 1.850")
	await _all_show("coins", 100, "the Guild took its 900")
	_equal([_game.cycle, _game.night, _probe.all_show("flown")], [2, 1, _in_each_game(REINFORCED)],
			"the second cycle begins, with the same broom")


## All of it from the yard, far from any counter, with the coins for everything.
func _a_changed_game_sells_nothing() -> void:
	_economy.balance = 5000
	_come_back()
	_put(LATE, YARD)
	await _wait(1.0)
	var stamps: PackedInt32Array = _game.stamps
	_sale.cheat_at_sale.rpc_id(_net.peer_at(LATE), _net.peer_at(SELLER))
	await _wait(0.6)
	_equal([_game.phase, _probe.all_show("coins"), _probe.all_show("flown"), _probe.all_show("unlocked")],
			[GameManagerNode.SETTLEMENT, _in_each_game(5000), _in_each_game(REINFORCED), _in_each_game([])],
			"forged messages neither sell nor buy nor win a thing")
	_equal([_game.stamps, str(_probe.all_show("sale_screen")).contains("COTA PAGA")], [stamps, false],
			"nor stamp anything, and the last sale's stamp is gone")


func _without_the_quota_the_broom_goes() -> void:
	_game.start_night(1, 3)
	_economy.balance = 300
	_come_back()
	await _put_at(LATE, _sale.desk().sale_point)
	await _press_twice(LATE)
	await _screen_says("sale_screen", "EM DÍVIDA", "a missed quota is stamped as such")
	await _all_show("flown", APPRENTICE, "and the group is back on its first broom")
	await _all_show("coins", 0, "with nothing")
	_equal([_game.cycle, _game.night], [1, 1], "on the first night")


## The trip itself is expedition_check's.
func _come_back() -> void:
	_game.depart()
	_game.come_home()


func _screen_says(screen: String, words: String, text: String) -> void:
	await _until(func() -> bool: return _probe.all_show(screen).all(
			func(written: String) -> bool: return words in written))
	_equal(_probe.all_show(screen).map(func(written: String) -> String:
		return words if words in written else written), _in_each_game(words), text)
