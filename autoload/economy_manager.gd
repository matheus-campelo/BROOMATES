class_name EconomyManagerNode
extends Node
## The group's coins, what moves them and what they bought: the night's sale, the torn
## page, the brooms, the teleport rescue and the quota (GDD 3.2, 3.3 and 6.2, CONTRACTS
## 4.4). Only the host runs this; whoever calls has already checked who asked and in which
## phase of the night. On the other computers GameManager keeps all of it equal to the
## host's, but for what each one wears.

signal balance_changed(new_balance: int)
## paid is how much of the quota the balance covers once the inspection fee is set aside.
signal quota_updated(paid: int, target: int)
signal torn_page_saved(spell_id: StringName)
signal cycle_quota_result(success: bool)
## Something that the save keeps is different now (CONTRACTS 8).
signal progress_changed

const DATA: EconomyData = preload("res://data/economy/economy.tres")
const FIRST_BROOM: BroomData = preload("res://data/brooms/apprentice_broom.tres")
## Each one better than those before it.
const BROOMS: Array[BroomData] = [FIRST_BROOM,
		preload("res://data/brooms/reinforced_broom.tres"),
		preload("res://data/brooms/caravel_broom.tres"),
		preload("res://data/brooms/turbo_broom.tres")]

## Below zero while the group owes a rescue.
var balance: int = 0:
	set(value):
		balance = value
		balance_changed.emit(balance)
		quota_updated.emit(quota_covered(), quota)
		progress_changed.emit()
var quota: int = 0:
	set(value):
		quota = value
		quota_updated.emit(quota_covered(), quota)
		progress_changed.emit()
## From 1, set by GameManager.
var cycle: int = 1
## Charges a night that the group's page of each spell gives, by spell id.
var pages: Dictionary[StringName, int] = {}
var equipped: Array[StringName] = []
var broom_id: StringName = FIRST_BROOM.id:
	set(value):
		broom_id = value
		progress_changed.emit()
## Hats and beards bought or earned, the group's for good.
var cosmetics_unlocked: Array[StringName] = []
## By slot; a slot that is not here has what the wizard comes with.
var cosmetics_equipped: Dictionary[StringName, StringName] = {}
## Host only: the same for each guest, by person, who finds it on when they come back.
var looks_of_guests: Dictionary[String, Dictionary] = {}


## Prices the cycle for this many players; alone, a player trains with the pair's quota.
func set_quota_for(players: int) -> void:
	var by_group: Array[PackedInt32Array] = [
			DATA.quota_2_players, DATA.quota_3_players, DATA.quota_4_players]
	quota = _nth(by_group[clampi(players, 2, 4) - 2], cycle)


func inspection_fee() -> int:
	return _nth(DATA.inspection_fee, cycle)


func rescue_cost() -> int:
	return _nth(DATA.rescue_cost, cycle)


func quota_covered() -> int:
	return clampi(balance - inspection_fee(), 0, quota)


## Never refused: a group without the coins owes them to its next sale.
func pay_rescue() -> void:
	balance -= rescue_cost()


## The last night is over: the Guild takes the fee and the quota, or the coins and the
## broom. Torn pages and cosmetics are the group's for good and stay either way.
func close_cycle() -> bool:
	var success: bool = quota_covered() == quota
	balance = balance - inspection_fee() - quota if success else 0
	if not success:
		broom_id = FIRST_BROOM.id
	cycle_quota_result.emit(success)
	return success


## What each page of the book is worth before synergy, in the order copied. A copy
## keeps its worth when another leaves, which is what makes the choice of copy matter.
func page_values(book: Array[SpellData]) -> Array[int]:
	var values: Array[int] = []
	var copies: Dictionary[StringName, int] = {}
	for spell: SpellData in book:
		copies[spell.id] = copies.get(spell.id, 0) + 1
		values.append(roundi(
				spell.base_value * _nth(DATA.copy_worth_percent, copies[spell.id]) / 100.0))
	return values


## The best combo that the book makes.
func synergy_of(book: Array[SpellData]) -> float:
	var themes: Dictionary[StringName, int] = {}
	for spell: SpellData in book:
		themes[spell.theme] = themes.get(spell.theme, 0) + 1
	var synergy: float = 1.0
	if themes.values().any(func(count: int) -> bool: return count >= 3):
		synergy = maxf(synergy, DATA.pure_edition)
	if themes.values().filter(func(count: int) -> bool: return count >= 2).size() >= 2:
		synergy = maxf(synergy, DATA.anomalous_fusion)
	return synergy


## torn is the position in the book of the page that the group keeps, -1 for none. It
## leaves before the synergy is counted.
func sale_value(book: Array[SpellData], torn: int = -1) -> int:
	var sold: Array[SpellData] = book.duplicate()
	var values: Array[int] = page_values(book)
	if torn >= 0:
		sold.remove_at(torn)
		values.remove_at(torn)
	var total: int = values.reduce(func(sum: int, value: int) -> int: return sum + value, 0)
	return roundi(total * synergy_of(sold))


## What the sale loses if the group keeps that page.
func tear_cost(book: Array[SpellData], torn: int) -> int:
	return sale_value(book) - sale_value(book, torn)


func sell_book(book: Array[SpellData], torn: int = -1) -> void:
	balance += sale_value(book, torn)
	if torn >= 0:
		var spell_id: StringName = book[torn].id
		pages[spell_id] = mini(pages.get(spell_id, 0) + 1, DATA.max_page_charges)
		torn_page_saved.emit(spell_id)
		progress_changed.emit()


func sell_loot(coins: int) -> void:
	balance += coins


## The model that the group flies; a save from another version may name one that is gone.
func broom() -> BroomData:
	for model: BroomData in BROOMS:
		if model.id == broom_id:
			return model
	return FIRST_BROOM


## False without the coins for it, or when it is no better than the one they have.
func buy_broom(model: BroomData) -> bool:
	if model.cost > balance or model.cost <= broom().cost:
		return false
	broom_id = model.id
	balance -= model.cost
	return true


## False without the coins for it, or for one that they have or that no coins buy.
func buy_cosmetic(cosmetic: CosmeticData) -> bool:
	if cosmetic.cost > balance or has_cosmetic(cosmetic) or not cosmetic.unlock_hint.is_empty():
		return false
	unlock_cosmetic(cosmetic.id)
	balance -= cosmetic.cost
	return true


## What every wizard comes with costs nothing and asks for nothing.
func has_cosmetic(cosmetic: CosmeticData) -> bool:
	return (cosmetics_unlocked.has(cosmetic.id)
			or (cosmetic.cost == 0 and cosmetic.unlock_hint.is_empty()))


## False when the group has no such page to add or no room for it tonight.
func equip_page(spell_id: StringName) -> bool:
	if (not pages.has(spell_id) or equipped.has(spell_id)
			or equipped.size() >= DATA.max_equipped_pages):
		return false
	equipped.append(spell_id)
	progress_changed.emit()
	return true


## The next choice of pages for the night, when the group has more than fit. With one bit
## for each page they have, counting goes through every choice.
func equip_next_pages() -> void:
	var owned: Array[StringName] = []
	owned.assign(pages.keys())
	var choice: int = 0
	for index: int in owned.size():
		choice |= int(equipped.has(owned[index])) << index
	var taken: Array[StringName] = []
	while true:
		choice = (choice + 1) % (1 << owned.size())
		taken = owned.filter(func(spell_id: StringName) -> bool:
			return choice >> owned.find(spell_id) & 1 == 1)
		if taken.size() == mini(owned.size(), DATA.max_equipped_pages):
			break
	equipped = taken
	progress_changed.emit()


func unlock_cosmetic(cosmetic_id: StringName) -> void:
	if not cosmetics_unlocked.has(cosmetic_id):
		cosmetics_unlocked.append(cosmetic_id)
		progress_changed.emit()


## An empty id is what the wizard comes with.
func equip_cosmetic(slot: StringName, cosmetic_id: StringName) -> void:
	if cosmetic_id.is_empty():
		cosmetics_equipped.erase(slot)
	else:
		cosmetics_equipped[slot] = cosmetic_id
	progress_changed.emit()


func keep_look(person: String, look: Dictionary) -> void:
	if look.is_empty():
		looks_of_guests.erase(person)
	else:
		looks_of_guests[person] = look.duplicate()
	progress_changed.emit()


## position counts from 1.
static func _nth(values: PackedInt32Array, position: int) -> int:
	return values[mini(position, values.size()) - 1]
