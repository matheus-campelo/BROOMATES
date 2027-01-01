extends BookGamesCheck # seconds: 39 # green: ^HUB TERMINALS SUMMARY: [1-9][0-9]* passed, 0 failed
## Two players and then a third get ready for the night on the home island: they pick the
## route, buy hats and beards for the group, wear them, change the pages that go along,
## and one of them drops out and comes back.
## Intent: docs/PROGRESS.md M2.10 "grupo escolhe 1 de 3 rotas no Mapa Estelar
## (modificadores/risco legíveis, mesma escolha em todos)" and "Espelho equipa
## chapéu/barba", docs/GDD.md 2.1 for the pages of the night, the prices of 6.3, and
## docs/CONTRACTS.md 7 for a host that decides.
## Run: godot --headless --path . --script res://tests/hub_terminals_check.gd

const HOST: int = 0
const BUYER: int = 1
const LATE: int = 2
const RISKS: Array = ["RISCO 1", "RISCO 2", "RISCO 3", "DIÁRIA"]
const PUSH: SpellData = preload("res://data/spells/telekinetic_push.tres")
const LEVITATION: SpellData = preload("res://data/spells/unstable_levitation.tres")
const SWAP: SpellData = preload("res://data/spells/swap.tres")
## In the open south of the yard, far from any counter.
const YARD: Vector3 = Vector3(6.0, 0.05, 14.0)

var _hub: HubProbe
var _guild: SaleCounter


func _new_probe() -> WinchProbe:
	_hub = HubProbe.new()
	return _hub


func _play() -> void:
	var save: EconomyManagerNode = root.get_node(^"EconomyManager") as EconomyManagerNode
	save.unlock_cosmetic(&"top_hat")
	save.equip_cosmetic(&"hat", &"top_hat")
	await _enter_with(2)
	_guild = _hub.desk()
	await _anyone_picks_the_route_of_all()
	await _a_hat_takes_coins_and_two_presses()
	await _what_is_theirs_takes_one_press()
	await _the_bucket_is_earned()
	await _a_lost_hat_comes_back_at_the_mirror()
	await _the_kept_pages_change_before_the_trip()
	await _who_enters_later_finds_it_all()
	await _a_changed_game_chooses_nothing()
	await _who_comes_back_wears_the_same()
	await _the_broom_leaves_with_the_route()
	await _close_room()
	_finish("HUB TERMINALS")


## GDD 4.2: one light modifier, one heavy, and one of each.
func _anyone_picks_the_route_of_all() -> void:
	await _put_at(BUYER, _hub.star_map().point)
	await _shows(BUYER, "prompt", "[E] Escolher outra rota")
	var least: Array = await _same_map(0, 1, "every game shows the same routes, on the one of least risk")
	await _tap(BUYER, KEY_E)
	var heavy: Array = await _same_map(1, 1, "a guest picks another one for everybody")
	await _put_at(HOST, _hub.star_map().point)
	await _tap_pad(HOST)
	var both: Array = await _same_map(2, 2, "and so does the host, with X of a gamepad")
	var offered: Array = least + heavy + both
	_equal(offered.all(func(modifier: String) -> bool: return offered.count(modifier) == 1), true,
			"no modifier is on two routes (%s)" % [offered])
	await _tap(HOST, KEY_E)
	await _tap(HOST, KEY_E)
	_equal(await _same_map(0, 1, "after the Daily Expedition comes the first"), least, "with what it had")


## The modifiers that every game shows for the route that is lit.
func _same_map(lit: int, modifiers: int, text: String) -> Array:
	await _until(func() -> bool: return _hub.all_show("routes").all(func(map: Array) -> bool: return map[1] == lit))
	var maps: Array = _hub.all_show("routes")
	_equal([maps[0].slice(0, 2), maps[0][2].size(), maps.all(func(map: Array) -> bool: return map == maps[0])],
			[[RISKS, lit], modifiers, true], text)
	return maps[0][2]


func _a_hat_takes_coins_and_two_presses() -> void:
	await _stand_before(BUYER, &"traffic_cone")
	await _shows(BUYER, "prompt", "Faltam 60 moedas para este cone")
	await _all_worn([["TopHat", "own"], ["own", "own"]], "the host comes dressed as the save says")
	_economy.balance = 230
	await _shows(BUYER, "prompt", "[E] Comprar este cone · 60 moedas")
	await _tap(BUYER, KEY_E)
	await _shows(BUYER, "prompt", "[E] de novo compra: sobram 170, a cota pede 900")
	await _tap(BUYER, KEY_E)
	await _all_worn([["TopHat", "own"], ["TrafficCone", "own"]], "every game sees the cone on who bought it")
	await _all_show("coins", 170, "for its price")
	_equal(_hub.all_show("marks").map(func(marks: Dictionary) -> String: return marks[&"traffic_cone"]),
			["DE VOCÊS", "EM USO"], "the stand tells each player whose it is")
	await _stand_before(BUYER, &"curled_moustache")
	await _shows(BUYER, "prompt", "[E] Comprar este bigode · 50 moedas")
	await _press_twice(BUYER)
	await _all_worn([["TopHat", "own"], ["TrafficCone", "CurledMoustache"]], "and the moustache with it")
	await _all_show("coins", 120, "for its own")


func _what_is_theirs_takes_one_press() -> void:
	await _stand_before(HOST, &"traffic_cone")
	await _shows(HOST, "prompt", "[E] Usar este cone")
	await _tap_pad(HOST)
	await _all_worn([["TrafficCone", "own"], ["TrafficCone", "CurledMoustache"]],
			"what one bought is for all of them, two at a time too")
	# Issue 100: X equipped the cone. The host has not switched back to the keyboard yet.
	await _shows(HOST, "prompt", "[X] Tirar este cone")
	await _tap(HOST, KEY_E)
	await _all_worn([["own", "own"], ["TrafficCone", "CurledMoustache"]], "E takes it off after X put it on")
	await _all_show("coins", 120, "for nothing more")


func _the_bucket_is_earned() -> void:
	await _stand_before(HOST, &"leaky_bucket")
	await _shows(HOST, "prompt", "Balde furado: perder o Grimório na primeira noite")
	_economy.unlock_cosmetic(&"leaky_bucket")
	await _shows(HOST, "prompt", "[E] Usar este balde")
	await _tap(HOST, KEY_E)
	await _all_worn([["LeakyBucket", "own"], ["TrafficCone", "CurledMoustache"]], "once earned, it is worn")


func _a_lost_hat_comes_back_at_the_mirror() -> void:
	_put(BUYER, YARD)
	await _until(func() -> bool: return _hub.own_place(BUYER).distance_to(YARD) < 0.3)
	_hub.tumble.rpc_id(_net.peer_at(BUYER))
	await _all_worn([["LeakyBucket", "own"], ["", ""]], "a tumble takes off what was bought too")
	_equal(_lying(), ["CurledMoustache", "TrafficCone"], "and it is what lies on the ground")
	await _until(func() -> bool: return not _hub.shown(HOST, BUYER)["tumbled"])
	# It still rolls, so the player goes after it.
	await _until(func() -> bool:
		_put(BUYER, _hub.loose_piece(BUYER, &"hat"))
		return "Pôr o chapéu" in str(_hub.shown_by(BUYER, "prompt")))
	await _shows(BUYER, "prompt", "[E] Pôr o chapéu de volta")
	await _tap(BUYER, KEY_E)
	await _all_worn([["LeakyBucket", "own"], ["TrafficCone", ""]], "whoever is next to it puts it back on")
	await _stand_before(BUYER, &"top_hat")
	await _shows(BUYER, "prompt", "[E] Usar esta cartola")
	await _tap(BUYER, KEY_E)
	await _all_worn([["LeakyBucket", "own"], ["TopHat", "CurledMoustache"]],
			"dressing again at the mirror puts it all back on, from wherever it was")
	_equal(_lying(), [], "with nothing left on the ground")


## In the host's game.
func _lying() -> Array[String]:
	var pieces: Array[String] = []
	for prop: Node in current_scene.find_children("*", "DetachedProp", true, false):
		if not prop.is_queued_for_deletion():
			pieces.append(String(prop.get_node(^"VisualPivot").get_child(0).get_child(0).name))
	pieces.sort()
	return pieces


## GDD 2.1 and 3.3: at most two of the kept pages go along.
func _the_kept_pages_change_before_the_trip() -> void:
	for spell: SpellData in [PUSH, LEVITATION, SWAP, SWAP]:
		_economy.sell_book([spell], 0)
		_economy.equip_page(spell.id)
	await _put_at(BUYER, _guild.page_point)
	await _shows(BUYER, "prompt", "[E] Trocar as páginas desta noite")
	for pages: String in ["Empurrão Telecinético + Levitação Instável | +1 + +1",
			"Empurrão Telecinético + Troca de Lugar | +1 + +2",
			"Levitação Instável + Troca de Lugar | +1 + +2",
			"Empurrão Telecinético + Levitação Instável | +1 + +1"]:
		await _all_show("page_screen", "2 DE 3 | %s | cargas em toda noite" % pages,
				"every game reads which pages go along")
		await _tap(BUYER, KEY_E)
	await _until(func() -> bool: return _economy.equipped == [PUSH.id, SWAP.id])


func _who_enters_later_finds_it_all() -> void:
	await _put_at(HOST, _hub.star_map().point)
	await _tap(HOST, KEY_E)
	await _same_map(1, 1, "the heavy route again")
	await _enter_with(3)
	await _same_map(1, 1, "who enters later finds the route of the others")
	await _all_worn([["LeakyBucket", "own"], ["TopHat", "CurledMoustache"], ["own", "own"]],
			"what each one wears")
	await _all_show("page_screen", "2 DE 3 | Empurrão Telecinético + Troca de Lugar | +1 + +2 | cargas em toda noite",
			"and the pages of the night")
	await _stand_before(LATE, &"traffic_cone")
	await _shows(LATE, "prompt", "[E] Usar este cone")
	await _tap(LATE, KEY_E)
	await _all_worn([["LeakyBucket", "own"], ["TopHat", "CurledMoustache"], ["TrafficCone", "own"]],
			"and wears what the group already has")


## All of it from the yard, with the coins for everything.
func _a_changed_game_chooses_nothing() -> void:
	_economy.balance = 5000
	_put(LATE, YARD)
	await _wait(1.0)
	var before: Array = _all_there_is()
	_hub.cheat_at_hub.rpc_id(_net.peer_at(LATE), _net.peer_at(BUYER))
	await _wait(0.6)
	_equal(_all_there_is(), before, "forged messages neither pick nor buy nor wear nor change a page")


func _all_there_is() -> Array:
	return ["routes", "coins", "unlocked", "worn", "page_screen"].map(_hub.all_show)


func _who_comes_back_wears_the_same() -> void:
	_hub.close_game.rpc_id(_net.peer_at(BUYER))
	await _until(func() -> bool: return _net.peer_at(BUYER) == 0)
	await _open_game(BUYER)
	await _until(func() -> bool: return _hub.games_showing(3) == 3, ARENA_SEC)
	await _all_worn([["LeakyBucket", "own"], ["TopHat", "CurledMoustache"], ["TrafficCone", "own"]],
			"who drops out and comes back wears the same")


## GDD 2.1: the route is for the preparation.
func _the_broom_leaves_with_the_route() -> void:
	await _put_at(LATE, _hub.star_map().point)
	_game.depart()
	await _shows(LATE, "prompt", "A rota desta noite já está traçada")
	await _tap(LATE, KEY_E)
	await _wait(0.6)
	await _same_map(1, 1, "after the broom left the route stays")
	_game.start_night(1, 2)
	await _same_map(0, 1, "and the next night has routes of its own, from the least risk")


func _stand_before(slot: int, id: StringName) -> void:
	var there: Vector3 = _hub.stand_of(id).global_transform * Vector3(0.0, 0.1, -1.0)
	_put(slot, there)
	await _until(func() -> bool: return _hub.own_place(slot).distance_to(there) < 0.3)


func _tap_pad(slot: int) -> void:
	_press_pad(slot, JOY_BUTTON_X, true)
	await _wait(0.1)
	_press_pad(slot, JOY_BUTTON_X, false)


## By player, the hat and the beard that every game shows.
func _all_worn(worn: Array, text: String) -> void:
	var by_player: Dictionary[int, Array] = {}
	for slot: int in worn.size():
		by_player[slot] = worn[slot]
	await _all_show("worn", by_player, text)
