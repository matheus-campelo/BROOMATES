class_name NightSale
extends Node
## The sale that ends the night (GDD 2.1 and 3.3, CONTRACTS 7.10): whatever of the
## grimoire and the loot is on the home island goes for coins, less the page that the
## group keeps. Any player closes it at the Guild's counter; only the host sells.
##
## Tree: OnlineWorld (online_world.tscn)
##       |- GreyboxArena, WizardPlayer, WizardCrew, Broom
##       |- HubIsland (Haven) > Office > SaleCounter
##       |- Crates > Grimoire; LootSync
##       '- NightSale (Node, after all of them)

enum Outcome { NIGHT, QUOTA_PAID, QUOTA_MISSED }

## The item over the crossing (docs/PROGRESS.md, M2.11), which would explain a richer night.
const BALLOON_CHEST: StringName = &"balloon_chest"

const MARKS: Array[String] = ["VENDIDO", "COTA PAGA", "EM DÍVIDA"]

var _torn: int = SaleCounter.NO_PAGE
var _is_full: bool = false
## Host only.
var _stamps: NightStamps = null
## Host only, both when the broom left: whoever drops out on the way does not lower the quota.
var _players: int = 0
var _chests: int = 0

@onready var _net: NetworkManagerNode = get_node(^"/root/NetworkManager")
@onready var _game: GameManagerNode = get_node(^"/root/GameManager")
@onready var _economy: EconomyManagerNode = get_node(^"/root/EconomyManager")
@onready var _audio: AudioManagerNode = get_node(^"/root/AudioManager")
@onready var _arena: GreyboxArena = $"../GreyboxArena"
@onready var _crew: WizardCrew = $"../WizardCrew"
@onready var _hud: PlayerHud = $"../WizardPlayer/PlayerHud"
@onready var _hub: Haven = $"../HubIsland"
@onready var _counter: SaleCounter = $"../HubIsland/Office/SaleCounter"
@onready var _book: Grimoire = $"../Crates/Grimoire"
@onready var _loot: LootSync = $"../LootSync"
@onready var _routes: RouteChoice = $"../RouteChoice"


func _ready() -> void:
	_counter.page_point.used.connect(func(_wizard: WizardPlayer) -> void:
		request_page.rpc_id(NetworkManagerNode.HOST_ID))
	_counter.sale_point.confirmed.connect(func() -> void:
		request_sale.rpc_id(NetworkManagerNode.HOST_ID))
	if multiplayer.is_server():
		_stamps = NightStamps.new(_crew, $"../Broom" as Broom)
		_game.phase_changed.connect(_count_who_leaves)
		_crew.guest_entered.connect(func(guest: int) -> void:
			share_page.rpc_id(guest, _torn, _is_full))
		for item: LootItem in _loot.loot:
			item.chipped.connect(func(coins: int) -> void:
				_stamps.count_hit(_net.slot_of(item.last_holder), coins))


func _physics_process(delta: float) -> void:
	if _stamps != null:
		_stamps.tick(delta)
	if _game.phase != GameManagerNode.SETTLEMENT:
		_counter.show_shut()
		return
	var book: Array[SpellData] = _book_at_home()
	_counter.show_open(book, _torn if _torn < book.size() else SaleCounter.NO_PAGE, _is_full,
			_scrap_at_home())


## Any player to the host: the next page of the book, or none after the last one. Before
## the trip there is no book on the counter, and it is the next choice of kept pages.
@rpc("any_peer", "call_local", "reliable")
func request_page() -> void:
	if _may_ask(_counter.page_point, GameManagerNode.PREPARATION):
		_economy.equip_next_pages()
	elif _may_ask(_counter.page_point, GameManagerNode.SETTLEMENT):
		var book: Array[SpellData] = _book_at_home()
		_torn = _torn + 1 if _torn + 1 < book.size() else SaleCounter.NO_PAGE
		_is_full = _torn != SaleCounter.NO_PAGE and (_economy.pages.get(book[_torn].id, 0)
				>= EconomyManagerNode.DATA.max_page_charges)
		for guest: int in _crew.get_guests():
			share_page.rpc_id(guest, _torn, _is_full)


## Any player to the host: sell it all and end the night.
@rpc("any_peer", "call_local", "reliable")
func request_sale() -> void:
	if not _may_ask(_counter.sale_point, GameManagerNode.SETTLEMENT):
		return
	var book: Array[SpellData] = _book_at_home()
	var torn: int = _torn if _torn < book.size() else SaleCounter.NO_PAGE
	var for_book: int = _economy.sale_value(book, torn)
	var for_loot: int = _scrap_at_home()
	_economy.sell_book(book, torn)
	_economy.sell_loot(for_loot)
	if torn != SaleCounter.NO_PAGE:
		_economy.equip_page(book[torn].id)
	var total: int = for_book + for_loot
	var last_cycle: int = _game.cycle
	var is_last_night: bool = _game.night == GameManagerNode.NIGHTS_PER_CYCLE
	var told: Dictionary[String, Variant] = _tell_of_the_night()
	_game.end_night()
	var outcome: Outcome = Outcome.NIGHT
	if is_last_night:
		outcome = Outcome.QUOTA_PAID if _game.cycle > last_cycle else Outcome.QUOTA_MISSED
	if not _net.local_training:
		told.merge({"copies": book.size(), "torn": int(torn != SaleCounter.NO_PAGE),
				"book_coins": for_book, "loot_coins": for_loot, "income": total,
				"outcome": String(Outcome.find_key(outcome)).to_lower()})
		EconomyLog.add(told)
	var stamps: PackedInt32Array = _stamps.give()
	for guest: int in _crew.get_guests():
		share_sale.rpc_id(guest, total, outcome, stamps)
	share_sale(total, outcome, stamps)


## Host to guest: which page stays with the group, and whether its spell takes no more
## charges.
@rpc("authority", "call_remote", "reliable")
func share_page(torn: int, is_full: bool) -> void:
	_torn = torn
	_is_full = is_full


## Host to guest, after the new night: what the sale gave and who gets which stamp.
@rpc("authority", "call_remote", "reliable")
func share_sale(total: int, outcome: Outcome, stamps: PackedInt32Array) -> void:
	_counter.show_sold(total, MARKS[outcome], _torn != SaleCounter.NO_PAGE)
	_torn = SaleCounter.NO_PAGE
	_game.stamps = stamps
	(_arena.prompts as CrewPrompts).stamps_line = "[G] Carimbos da noite no verso do Contrato"
	_audio.play_ui(&"ui_denied" if outcome == Outcome.QUOTA_MISSED else &"ring_success")
	_hud.show_news(_news(total, outcome))


func _news(total: int, outcome: Outcome) -> String:
	match outcome:
		Outcome.QUOTA_PAID:
			return "Cota paga! Ciclo %d: a nova cota é %s" % [_game.cycle,
					Coins.text(_economy.quota)]
		Outcome.QUOTA_MISSED:
			return "Cota não paga: a Guilda levou as moedas e a vassoura"
	return "+%s moedas. Começa a noite %d de %d" % [Coins.text(total), _game.night,
			GameManagerNode.NIGHTS_PER_CYCLE]


func _may_ask(point: Interactable, phase: StringName) -> bool:
	return (multiplayer.is_server() and _game.phase == phase
			and point.is_used_by(_crew.wizard_of(multiplayer.get_remote_sender_id()),
			RescueSync.LATE_M))


func _count_who_leaves(phase: StringName) -> void:
	if phase == GameManagerNode.EXPEDITION:
		_players = _game.count_players()
		_chests = _loot.loot.filter(func(item: LootItem) -> bool:
			return item.data != null and item.data.id == BALLOON_CHEST).size()


## Of EconomyLog.COLUMNS, what the next night changes.
func _tell_of_the_night() -> Dictionary[String, Variant]:
	return {
		"day_utc": Time.get_date_string_from_system(true),
		"version": _net.door.version,
		"room": _net.world_seed,
		"players": _players,
		"cycle": _game.cycle,
		"night": _game.night,
		"route": "+".join(_routes.flown.map(func(modifier: RouteModifierData) -> String:
			return modifier.id)),
		"daily": int(_game.daily > 0),
		"balance": _economy.balance,
		"fee": _economy.inspection_fee(),
		"quota": _economy.quota,
		"balloon_chests": _chests,
	}


## One that hangs from its balloon is not home yet.
func _book_at_home() -> Array[SpellData]:
	if _book.is_adrift() or not _hub.holds(_book.global_position):
		return []
	return _book.get_pages()


func _scrap_at_home() -> int:
	return _loot.loot.reduce(func(sum: int, item: LootItem) -> int:
		return sum + (item.worth() if _hub.holds(item.global_position) else 0), 0)
