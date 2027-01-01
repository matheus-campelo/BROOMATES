class_name GameManagerNode
extends Node
## Which night it is and what the group is doing in it (GDD 2.1 and 2.2, CONTRACTS 5.3).
## Only the host runs this; whoever calls has already checked who asked. The other
## computers hear from it the clock of the storm, and which night it is with everything
## that the group has.

signal phase_changed(new_phase: StringName)
signal night_started(cycle: int, night: int)
## Host only, once phase_changed has put another island up here: time to lay the night out on
## it. A guest may not have it yet.
signal island_changed
## Once a second while the storm is on its way.
signal storm_timer_updated(seconds_left: float)
signal storm_expired
signal stamps_given

const NIGHTS_PER_CYCLE: int = 3

## On the home island, before leaving.
const PREPARATION: StringName = &"preparation"
## From leaving the home island until landing back on it.
const EXPEDITION: StringName = &"expedition"
## Back home, selling what came along.
const SETTLEMENT: StringName = &"settlement"
const NO_STORM: float = -1.0
## In stamps, the slot of one that no player earned. Not in NightStamps, which loads the
## wizards: the contract that they hold reads this, and the two would wait for each other.
const NOBODY: int = -1

var cycle: int = 1
var night: int = 1
## How many nights the match has begun. Unlike the night, it never goes back, so the
## nights after a lost cycle have islands of their own too (IslandLayout).
var nights: int = 0
## The UTC day, counted from 1970, whose Daily Expedition is tonight's island; 0 while it is
## an island of the group's own.
var daily: int = 0
var phase: StringName = PREPARATION
## Who earned what on the night just sold, as NightStamps.give writes it; empty before
## the first sale. NightSale brings it to everybody.
var stamps: PackedInt32Array = []:
	set(value):
		stamps = value
		stamps_given.emit()
## Host only: seconds until the storm arrives, 0 once it is here.
var _storm_s: float = NO_STORM

## Beside this node, not under /root: the checks run several games in one process.
@onready var _net: NetworkManagerNode = get_node(^"../NetworkManager")
@onready var _economy: EconomyManagerNode = get_node(^"../EconomyManager")


func _ready() -> void:
	# Before any scene writes a text, and over the system's own locale.
	TranslationServer.set_locale(SettingsFile.language(SettingsFile.read()))
	_net.peer_connected_game.connect(_fit_quota.unbind(1))
	_net.peer_disconnected_game.connect(_fit_quota.unbind(1))
	_net.match_started.connect(_on_match_started)
	_net.connection_state_changed.connect(func(_state: StringName) -> void: _storm_s = NO_STORM)
	# After _fit_quota, so that whoever enters hears the quota that counts them.
	_net.peer_connected_game.connect(_tell_night.unbind(1))
	_economy.progress_changed.connect(_tell_night)
	_fit_quota()


func _physics_process(delta: float) -> void:
	if _storm_s <= 0.0:
		return
	var shown_s: int = ceili(_storm_s)
	_storm_s = maxf(_storm_s - delta, 0.0)
	if ceili(_storm_s) != shown_s:
		share_storm.rpc(ceili(_storm_s))


## Whatever was going on, the group is home and this night is ahead of it.
func start_night(new_cycle: int, new_night: int) -> void:
	cycle = new_cycle
	night = new_night
	nights += 1
	daily = 0
	_economy.cycle = cycle
	_set_phase(PREPARATION)
	_fit_quota()
	island_changed.emit()
	night_started.emit(cycle, night)


## Another island for the same night: that of the Daily Expedition of this day, or with 0 the
## group's own again. Nothing else of the night starts over.
func visit(day: int) -> void:
	if phase == PREPARATION and day != daily:
		daily = day
		_set_phase(PREPARATION)
		island_changed.emit()


## Each step of the night answers false out of its turn: two players may ask at once.
func depart() -> bool:
	return _go(PREPARATION, EXPEDITION)


func come_home() -> bool:
	return _go(EXPEDITION, SETTLEMENT)


## The raid starts and the Arcane Storm is on its way (GDD 2.2). One is enough: landing
## on the island again does not buy more time.
func call_storm(seconds: float) -> bool:
	if phase != EXPEDITION or _storm_s != NO_STORM:
		return false
	_storm_s = seconds
	share_storm.rpc(ceili(_storm_s))
	return true


## Whoever enters in the middle of the raid hears the clock too.
func tell_storm(guest: int) -> void:
	if _storm_s != NO_STORM:
		share_storm.rpc_id(guest, ceili(_storm_s))


func end_night() -> bool:
	if phase != SETTLEMENT:
		return false
	_net.free_kept_slots()
	if night < NIGHTS_PER_CYCLE:
		start_night(cycle, night + 1)
	elif _economy.close_cycle():
		start_night(cycle + 1, 1)
	else:
		start_night(1, 1)
	return true


## A match may have ended in the middle of a night: the next one starts it over.
func _on_match_started() -> void:
	if multiplayer.is_server():
		nights = 0
		start_night(cycle, night)


## Whoever is still loading the match counts too.
func count_players() -> int:
	return range(NetworkManagerNode.MAX_PLAYERS).filter(
			func(slot: int) -> bool: return _net.peer_at(slot) != 0).size()


## The quota follows the group until it leaves for the first night, then stays.
func _fit_quota() -> void:
	if multiplayer.is_server() and night == 1 and phase == PREPARATION:
		_economy.set_quota_for(count_players())


## Host to everyone, the host too: the clock that the whole group reads.
@rpc("authority", "call_local", "reliable")
func share_storm(seconds_left: int) -> void:
	storm_timer_updated.emit(float(seconds_left))
	if seconds_left == 0:
		storm_expired.emit()


## Only to who is in the room: whoever is still at the door has a save of their own open,
## which these numbers would end up in.
func _tell_night() -> void:
	if not multiplayer.is_server():
		return
	for slot: int in NetworkManagerNode.MAX_PLAYERS:
		var guest: int = _net.peer_at(slot)
		if guest != 0 and guest != NetworkManagerNode.HOST_ID:
			share_goods.rpc_id(guest, _economy.pages, _economy.equipped,
					_economy.cosmetics_unlocked)
			share_night.rpc_id(guest, cycle, night, nights, daily, phase, _economy.balance,
					_economy.quota, _economy.broom_id)


## Host to guest: the pages that the group kept, those that go along tonight, and the
## hats and beards of the group.
@rpc("authority", "call_remote", "reliable")
func share_goods(pages: Dictionary[StringName, int], equipped: Array[StringName],
		cosmetics: Array[StringName]) -> void:
	_economy.pages = pages
	_economy.equipped = equipped
	_economy.cosmetics_unlocked = cosmetics
	_economy.progress_changed.emit()


## Host to guest: which night it is, how far from the quota the group is and its broom.
@rpc("authority", "call_remote", "reliable")
func share_night(new_cycle: int, new_night: int, new_nights: int, new_daily: int,
		new_phase: StringName, balance: int, quota: int, broom_id: StringName) -> void:
	var is_new: bool = new_phase != phase or new_nights != nights or new_daily != daily
	cycle = new_cycle
	night = new_night
	nights = new_nights
	daily = new_daily
	_economy.cycle = cycle
	_economy.balance = balance
	_economy.quota = quota
	_economy.broom_id = broom_id
	if is_new:
		_set_phase(new_phase)


func _go(from: StringName, to: StringName) -> bool:
	if phase != from:
		return false
	_set_phase(to)
	return true


func _set_phase(new_phase: StringName) -> void:
	phase = new_phase
	_storm_s = NO_STORM
	_tell_night()
	phase_changed.emit(phase)
