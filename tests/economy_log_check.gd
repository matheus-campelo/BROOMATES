extends LootGamesCheck
## Two, three and four players sell their nights, and each night becomes one line in a file of
## the host, which tells the groups apart and says nothing of who played.
## Intent: docs/PROGRESS.md M3.11 ("telemetria local registra receita/noite separando
## duplas/trios/quartetos", "sem envio externo"), whether the crossing had balloon chests, the
## quotas of docs/GDD.md 6.2 and the columns of docs/CONTRACTS.md 8.1.
## Run: godot --headless --path . --script res://tests/economy_log_check.gd

const HOST: int = 0
const THIRD: int = 2
const SCRAP: Array[StringName] = [&"expired_can", &"car_battery", &"bottle_crate"]
const CAN: int = 0
const BATTERY: int = 1
const BOTTLES: int = 2
const HEADER: String = ("day_utc;version;room;players;cycle;night;route;daily;copies;torn;"
		+ "book_coins;loot_coins;income;balance;fee;quota;outcome;balloon_chests")
## Its place in a row, from the players on.
const INCOME: int = 9
## A draw and the third of its routes, the one with two modifiers.
const DRAW: int = 4
const BOTH: int = 2

var _sale: SaleProbe
var _path: String = "user://economy_log_check_%d.csv" % OS.get_process_id()
var _rows: Array[String] = []
## Of the first row, in case the suite goes past midnight.
var _first_day: String = Time.get_date_string_from_system(true)


func _new_probe() -> WinchProbe:
	_sale = SaleProbe.new()
	return _sale


func _play() -> void:
	EconomyLog.path = _path
	# As a full disk leaves it: there, and without the names of its columns.
	FileAccess.open(_path, FileAccess.WRITE).close()
	await _enter_with(2)
	await _two_keep_a_page()
	await _open_game(THIRD)
	await _three_on_the_daily_with_chests()
	await _one_of_three_drops_out()
	await _enter_with(4)
	await _four_pay_the_quota()
	await _a_disk_that_refuses_stops_nobody()
	await _close_room()
	DirAccess.remove_absolute(_path)
	_finish("ECONOMY LOG")


## GDD 3.3: two pushes and a levitation, of which the second push stays: 140 for the others.
func _two_keep_a_page() -> void:
	_routes_of_night()._tell(DRAW, BOTH)
	_game.depart()
	(current_scene.get_node(^"GrimoireSync") as GrimoireSync)._share(
			PackedInt32Array([1, 2, 4]), -1, Grimoire.SAFE)
	_come_home_with([CAN, BATTERY])
	await _put_at(HOST, _sale.desk().page_point)
	for page: int in 3:
		await _tap(HOST, KEY_E)
		await _wait(0.2)
	await _sells("2;1;1;%s;0;3;1;140;50;190;190;0;900;night;0" % _names(
			RouteChoice.routes_of(DRAW, 1)[BOTH]), "a pair, its route, the page it kept and what it earned")


## The chests are gone when they come home, but they were there to be found. The third is in the
## room when the broom leaves, still loading the match.
func _three_on_the_daily_with_chests() -> void:
	var day: int = RouteChoice.today()
	_game.visit(day)
	_routes_of_night()._tell(DRAW, RouteChoice.DAILY)
	# The real item comes with the crossing (M2.11).
	var chest: ItemData = load("res://data/items/%s.tres" % SCRAP[CAN]).duplicate()
	chest.id = &"balloon_chest"
	_sync().lay_out([chest, load("res://data/items/%s.tres" % SCRAP[BATTERY]), chest])
	_equal((current_scene.get_node(^"WizardCrew") as WizardCrew).get_guests().size(), 1,
			"the broom leaves before the third is on the island")
	_game.depart()
	await _enter_with(3)
	_come_home_with([BOTTLES])
	await _sells("3;1;2;%s;1;0;0;0;45;45;235;0;900;night;2" % _names(
			RouteChoice.daily_route(day)), "three, on a Daily Expedition with two balloon chests")


func _one_of_three_drops_out() -> void:
	_routes_of_night()._tell(DRAW, BOTH)
	_game.depart()
	_probe.crash_game.rpc_id(_net.peer_at(THIRD))
	await _until(func() -> bool: return _net.peer_at(THIRD) == 0, NOTICED_SEC)
	_come_home_with([])
	await _sells("3;1;3;%s;0;0;0;0;0;0;235;0;900;quota_missed;0" % _names(
			RouteChoice.routes_of(DRAW, 1)[BOTH]), "still three after one dropped out, and the quota missed")


func _four_pay_the_quota() -> void:
	_game.start_night(1, 3)
	_economy.balance = 1255
	_routes_of_night()._tell(DRAW, BOTH)
	_game.depart()
	_come_home_with([BOTTLES])
	await _sells("4;1;3;%s;0;0;0;0;45;45;1300;0;1300;quota_paid;0" % _names(
			RouteChoice.routes_of(DRAW, 1)[BOTH]), "four, who paid theirs")


func _a_disk_that_refuses_stops_nobody() -> void:
	EconomyLog.path = "user://no_such_folder_%d/log.csv" % OS.get_process_id()
	_game.depart()
	_come_home_with([])
	await _closes_the_sale(0)
	_equal([_game.cycle, _game.night], [2, 2], "without the file the night is sold all the same")
	_equal(_written(), _rows, "and what was in it stays")


func _come_home_with(pieces: Array[int]) -> void:
	_lay_out(SCRAP)
	_game.come_home()
	for index: int in pieces:
		_lay(index, _sale.desk().sale_point.global_position + Vector3(1.0 + index * 0.4, -0.8, -1.5))


func _sells(row: String, text: String) -> void:
	await _closes_the_sale(int(row.get_slice(";", INCOME)))
	if _rows.is_empty():
		_rows.append(HEADER)
	_rows.append("today;%s;%d;%s" % [ProjectSettings.get_setting("application/config/version"),
			_net.world_seed, row])
	_equal(_written(), _rows, text)


func _closes_the_sale(coins: int) -> void:
	var nights: int = _game.nights
	await _put_at(HOST, _sale.desk().sale_point)
	await _shows(HOST, "prompt", "[E] Fechar a venda e a noite · %d moedas" % coins)
	await _press_twice(HOST)
	await _until(func() -> bool: return _game.nights > nights)


## Line by line, with "today" for a date in UTC that is.
func _written() -> Array[String]:
	var lines: Array[String] = []
	lines.assign(Array(FileAccess.get_file_as_string(_path).split("\n", false)).map(
			func(line: String) -> String:
				var day: String = line.get_slice(";", 0)
				var is_today: bool = day in [_first_day, Time.get_date_string_from_system(true)]
				return line.replace(day, "today") if is_today else line))
	return lines


func _names(modifiers: Array) -> String:
	return "+".join(modifiers.map(func(modifier: RouteModifierData) -> String: return modifier.id))


func _routes_of_night() -> RouteChoice:
	return current_scene.get_node(^"RouteChoice") as RouteChoice
