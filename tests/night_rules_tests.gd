class_name NightRulesTests
extends RefCounted
## The nights, the quota, the grimoire and the brooms with the prices that ship, on the
## game's own GameManager and EconomyManager. Called by tests/run_tests.gd.
## Intent: docs/GDD.md 2.1, 2.2, 3.2, 3.3 and 6.2, and the approved prices of the spells, 70
## each, and of the hats and beards (docs/CONTRACTS.md 4.3). Every number is typed from
## there.

const PUSH: SpellData = preload("res://data/spells/telekinetic_push.tres")
const LEVITATION: SpellData = preload("res://data/spells/unstable_levitation.tres")
const SWAP: SpellData = preload("res://data/spells/swap.tres")

var _game: GameManagerNode
var _economy: EconomyManagerNode
## Gets (actual, expected, label).
var _equal: Callable


func run(tree: SceneTree, equal: Callable) -> void:
	_game = tree.root.get_node(^"GameManager")
	_economy = tree.root.get_node(^"EconomyManager")
	_equal = equal
	for test: Callable in [
			_test_prices_of_each_cycle, _test_sale_and_synergy, _test_cost_of_each_copy,
			_test_pages_kept_and_equipped, _test_rescue_leaves_a_debt, _test_three_nights,
			_test_storm_of_a_raid, _test_quota_and_fee_are_both_due, _test_quota_missed_starts_over,
			_test_brooms_and_their_prices, _test_no_broom_is_a_step_back, _test_prices_of_hats_and_beards,
			_test_words_after_a_purchase]:
		_start_over()
		test.call()
	_start_over()


func _start_over() -> void:
	_economy.balance = 0
	_economy.pages.clear()
	_economy.equipped.clear()
	_economy.broom_id = &"apprentice_broom"
	_game.start_night(1, 1)


## GDD 6.2, the whole table: fee, rescue, and the quota of 1, 2, 3 and 4 players.
func _test_prices_of_each_cycle() -> void:
	var table: Dictionary[int, Array] = {
		1: [0, 60, 900, 900, 1150, 1300],
		2: [100, 75, 1500, 1500, 1850, 2100],
		3: [200, 90, 1900, 1900, 2300, 2600],
		4: [320, 110, 2350, 2350, 2850, 3200],
		9: [320, 110, 2350, 2350, 2850, 3200],
	}
	for cycle: int in table:
		_economy.cycle = cycle
		var found: Array = [_economy.inspection_fee(), _economy.rescue_cost()]
		for players: int in [1, 2, 3, 4]:
			_economy.set_quota_for(players)
			found.append(_economy.quota)
		_equal.call(found, table[cycle], "prices of cycle %d" % cycle)


## GDD 3.3: copies worth 100/60/40 %, 1.65 for 3+ of a theme, 1.35 for 2+ of each of two.
func _test_sale_and_synergy() -> void:
	_sells_for([], 0, "an empty book")
	_sells_for([PUSH, LEVITATION], 140, "two spells without a pattern")
	_sells_for([PUSH, LEVITATION, SWAP], 210, "three different spells")
	_sells_for([PUSH, PUSH, PUSH], 231, "three equal ones, more than three different")
	_sells_for([PUSH, PUSH, PUSH, PUSH], 277, "four equal ones, the last worth what the third is")
	_sells_for([PUSH, LEVITATION, PUSH], 300, "a pure edition of two spells")
	_sells_for([PUSH, PUSH, LEVITATION, LEVITATION], 370, "a pure edition of two pairs")
	_sells_for([SWAP, PUSH, SWAP, LEVITATION], 340, "an anomalous fusion")
	_sells_for([PUSH, PUSH, LEVITATION, SWAP, SWAP], 485, "both combos at once, where the best one counts")


func _sells_for(book: Array[SpellData], coins: int, what: String) -> void:
	_equal.call(_economy.sale_value(book), coins, "%s: %d coins" % [what, coins])


## GDD 3.3: the group picks which copy to tear, and the page leaves before the synergy.
func _test_cost_of_each_copy() -> void:
	var equal_ones: Array[SpellData] = [PUSH, PUSH, PUSH]
	_equal.call([0, 1, 2].map(func(copy: int) -> int: return _economy.tear_cost(equal_ones, copy)),
			[161, 133, 119], "each of three copies costs less to tear than the one before")
	_equal.call(_economy.tear_cost([PUSH, PUSH, LEVITATION, LEVITATION], 1), 70,
			"a second copy leaves without breaking the combo")
	_equal.call(_economy.tear_cost([PUSH, LEVITATION, SWAP, SWAP], 1), 158, "an only copy breaks it")
	_economy.sell_book(equal_ones, 1)
	_equal.call([_economy.balance, _economy.pages], [98, {&"telekinetic_push": 1}],
			"the sale pays for the two left, and the torn one becomes a page")


## GDD 3.3: a repeated page adds a charge, up to 2, and at most 2 pages go along.
func _test_pages_kept_and_equipped() -> void:
	var charges: Array[int] = []
	for time: int in 3:
		_economy.sell_book([PUSH], 0)
		charges.append(_economy.pages[PUSH.id])
	_equal.call(charges, [1, 2, 2], "a page torn again has one more charge, 2 at most")
	_equal.call(_economy.equip_page(SWAP.id), false, "a page that the group does not have stays out")
	_economy.sell_book([LEVITATION, SWAP], 0)
	_economy.sell_book([SWAP], 0)
	_equal.call([PUSH.id, PUSH.id, LEVITATION.id, SWAP.id].map(_economy.equip_page),
			[true, false, true, false], "two different pages go along, not three")
	_economy.unequip_page(PUSH.id)
	_equal.call([_economy.equip_page(SWAP.id), _economy.equipped],
			[true, [&"unstable_levitation", &"swap"]], "one left home makes room for another")


## GDD 2.1: a rescue without the coins comes out of the next sale.
func _test_rescue_leaves_a_debt() -> void:
	_economy.pay_rescue()
	_equal.call([_economy.balance, _economy.quota_covered()], [-60, 0], "a rescue without coins is owed")
	_economy.sell_book([PUSH, LEVITATION, SWAP])
	_equal.call(_economy.balance, 150, "and the next sale pays it")


## GDD 2.1 and 2.2: prepare, leave, come home, settle, three times.
func _test_three_nights() -> void:
	var said: Array[String] = []
	var on_phase: Callable = func(phase: StringName) -> void: said.append(phase)
	var on_night: Callable = func(cycle: int, night: int) -> void: said.append("%d/%d" % [cycle, night])
	_game.phase_changed.connect(on_phase)
	_game.night_started.connect(on_night)
	_equal.call([_game.come_home(), _game.end_night(), said], [false, false, []],
			"nobody comes home before leaving")
	_equal.call([_game.depart(), _game.depart(), _game.end_night(), _game.come_home(), _game.end_night(),
			_game.end_night()], [true, false, false, true, true, false], "each step happens once, in its turn")
	_equal.call(said, ["expedition", "settlement", "preparation", "1/2"], "and says so")
	_economy.balance = 900
	_play_night()
	_equal.call([_game.night, _economy.balance], [3, 900], "the quota waits for the third night")
	_play_night()
	_equal.call([_game.cycle, _game.night, _economy.balance, _economy.quota], [2, 1, 0, 1500],
			"which takes it and opens the next cycle, with its own quota")
	_game.phase_changed.disconnect(on_phase)
	_game.night_started.disconnect(on_night)


## GDD 2.2 and CONTRACTS 5.3: the clock of a raid starts once, runs out once, and stops
## when the group is home.
func _test_storm_of_a_raid() -> void:
	var said: Array = []
	var on_clock: Callable = func(seconds: float) -> void: said.append(seconds)
	var on_end: Callable = func() -> void: said.append("storm")
	_game.storm_timer_updated.connect(on_clock)
	_game.storm_expired.connect(on_end)
	_equal.call([_game.call_storm(9.0), said], [false, []], "no storm before the group leaves")
	_game.depart()
	_equal.call([_game.call_storm(2.5), _game.call_storm(480.0)], [true, false],
			"landing on the island again buys no time")
	for half_second: int in 8:
		_game._physics_process(0.5)
	_equal.call(said, [3.0, 2.0, 1.0, 0.0, "storm"], "it tells each second and arrives once")
	_game.start_night(1, 2)
	_game.depart()
	_game.call_storm(9.0)
	_game.come_home()
	said.clear()
	_game._physics_process(2.0)
	_equal.call(said, [], "at home nobody waits for it any more")
	_game.storm_timer_updated.disconnect(on_clock)
	_game.storm_expired.disconnect(on_end)


func _play_night() -> void:
	_game.depart()
	_game.come_home()
	_game.end_night()


## GDD 6.2: the inspection fee is charged when the cycle closes, on top of the quota.
func _test_quota_and_fee_are_both_due() -> void:
	_game.start_night(2, 1)
	_game.start_night(2, 3)
	_economy.balance = 1599
	_equal.call(_economy.quota_covered(), 1499, "the fee is set aside before the quota is counted")
	_economy.balance = 1640
	_play_night()
	_equal.call([_game.cycle, _game.night, _economy.balance], [3, 1, 40], "what is over both stays with the group")


## GDD 2.1 and 3.3: one coin short is the end of the run, but torn pages are for good.
func _test_quota_missed_starts_over() -> void:
	_economy.sell_book([PUSH], 0)
	_game.start_night(2, 1)
	_game.start_night(2, 3)
	_economy.balance = 1599
	_play_night()
	_equal.call([_game.cycle, _game.night, _economy.balance, _economy.quota, _economy.pages],
			[1, 1, 0, 900, {&"telekinetic_push": 1}], "without the quota the run starts over with its pages")


## GDD 3.2, the table of the models: the price, the places in the basket, more speed and
## stability than the first one, and a stronger or a magnetic winch.
func _test_brooms_and_their_prices() -> void:
	var first: BroomData = EconomyManagerNode.BROOMS[0]
	var found: Array[Array] = []
	for broom: BroomData in EconomyManagerNode.BROOMS:
		found.append([broom.id, broom.cost, broom.cargo_slots, broom.max_speed > first.max_speed
				and broom.stability > first.stability and broom.winch_strength > first.winch_strength,
				broom.winch_aim_cos < first.winch_aim_cos])
	_equal.call(found, [
		[&"apprentice_broom", 0, 2, false, false],
		[&"reinforced_broom", 500, 3, true, false],
		[&"caravel_broom", 1600, 5, true, false],
		[&"turbo_broom", 3500, 5, true, true],
	], "the four brooms are the ones of the GDD")
	var last: BroomData = EconomyManagerNode.BROOMS[3]
	_equal.call([snappedf(last.lift_accel / first.lift_accel, 0.001),
			snappedf(last.forward_accel / first.forward_accel, 0.001)], [1.35, 1.35],
			"and the last has 35 % more torque")


func _test_no_broom_is_a_step_back() -> void:
	_economy.balance = 2100
	_equal.call([_economy.buy_broom(EconomyManagerNode.BROOMS[2]),
			_economy.buy_broom(EconomyManagerNode.BROOMS[1]), _economy.balance, _economy.broom_id],
			[true, false, 500, &"caravel_broom"], "nobody buys a broom that is worse than theirs")


## The approved list: two that every wizard comes with, and one hat that no coins buy.
func _test_prices_of_hats_and_beards() -> void:
	var found: Dictionary[StringName, Array] = {}
	for file: String in ResourceLoader.list_directory("res://data/cosmetics"):
		if file.ends_with(".tres"):
			var cosmetic: CosmeticData = load("res://data/cosmetics/" + file) as CosmeticData
			found[cosmetic.id] = [cosmetic.slot, cosmetic.cost, not cosmetic.unlock_hint.is_empty()]
	found.sort()
	_equal.call(found, {
		&"chef_hat": [&"hat", 90, false],
		&"curled_moustache": [&"beard", 50, false],
		&"full_beard": [&"beard", 0, false],
		&"leaky_bucket": [&"hat", 0, true],
		&"pointed_hat": [&"hat", 0, false],
		&"short_braid": [&"beard", 80, false],
		&"top_hat": [&"hat", 150, false],
		&"traffic_cone": [&"hat", 60, false],
	}, "hats and beards cost what was approved")


## A bug of M2.6: the host sells inside the second press, and what the stand said next was
## blank for five seconds.
func _test_words_after_a_purchase() -> void:
	var point: ConfirmPoint = ConfirmPoint.new()
	_game.add_child(point)
	point.offer("comprar", "de novo compra")
	point.confirmed.connect(point.offer.bind("é de vocês", ""))
	for expected: String in ["de novo compra", "é de vocês"]:
		point.used.emit(null)
		point._process(0.0)
		_equal.call(point.words, expected, "the stand says '%s'" % expected)
	point.free()
