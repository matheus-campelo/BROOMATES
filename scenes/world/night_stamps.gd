class_name NightStamps
extends RefCounted
## Host only: what each player did for the Guild's stamps of the night (GDD 3.6). The
## Contract shows them on its back (GuildContract).

enum Award { BUTTERFINGERS, BALD, STOWAWAY }

## Below this much flight, nobody can be told to have sat it out.
const MIN_ABOARD_S: float = 20.0

## By slot: coins lost in hits, hats and beards lost, seconds aboard and at the controls.
var _coins: Dictionary[int, int] = {}
var _bare: Dictionary[int, int] = {}
var _aboard_s: Dictionary[int, float] = {}
var _busy_s: Dictionary[int, float] = {}
var _crew: WizardCrew = null
var _broom: Broom = null
## The wizards already listened to.
var _heard: Array[Node] = []


func _init(crew: WizardCrew, broom: Broom) -> void:
	_crew = crew
	_broom = broom


func tick(delta: float) -> void:
	_heard = _heard.filter(func(wizard: Variant) -> bool: return is_instance_valid(wizard))
	for slot: int in NetworkManagerNode.MAX_PLAYERS:
		var wizard: Node = _crew.wizard_at(slot)
		if wizard != null and not _heard.has(wizard):
			_heard.append(wizard)
			wizard.connect(&"cosmetic_detached", _count_bare.bind(slot).unbind(2))
	if _broom.is_anchored():
		return
	for rider: Node in _broom.get_crew().occupants():
		var slot: int = _crew.slot_of(rider)
		_aboard_s[slot] = _aboard_s.get(slot, 0.0) + delta
		if _is_busy(rider):
			_busy_s[slot] = _busy_s.get(slot, 0.0) + delta


func count_hit(slot: int, coins: int) -> void:
	if slot != GameManagerNode.NOBODY:
		_coins[slot] = _coins.get(slot, 0) + coins


## Two numbers for each Award, in its order: the slot, or NOBODY, and how much. The next
## night starts from nothing.
func give() -> PackedInt32Array:
	var idle: Dictionary[int, int] = {}
	for slot: int in _aboard_s:
		if _aboard_s[slot] >= MIN_ABOARD_S:
			idle[slot] = 100 - roundi(100.0 * _busy_s.get(slot, 0.0) / _aboard_s[slot])
	if idle.size() < 2:
		idle.clear()  # alone aboard, there is nobody to hide behind
	var stamps: PackedInt32Array = _most(_coins) + _most(_bare) + _most(idle)
	for count: Dictionary in [_coins, _bare, _aboard_s, _busy_s]:
		count.clear()
	return stamps


## The first of them in a tie.
func _most(counts: Dictionary[int, int]) -> PackedInt32Array:
	var worst: int = GameManagerNode.NOBODY
	for slot: int in NetworkManagerNode.MAX_PLAYERS:
		if counts.get(slot, 0) > counts.get(worst, 0):
			worst = slot
	return [worst, counts.get(worst, 0)]


func _count_bare(slot: int) -> void:
	_bare[slot] = _bare.get(slot, 0) + 1


## Seats without an axis work with the shield or the winch.
func _is_busy(rider: Node) -> bool:
	var crew: BroomCrew = _broom.get_crew()
	return (SeatHands.is_steering(rider)
			or _broom.get_shield().is_up() and crew.can_use(rider, &"shield")
			or _broom.get_winch().get_state() != Winch.State.STOWED and crew.can_use(rider, &"winch"))
