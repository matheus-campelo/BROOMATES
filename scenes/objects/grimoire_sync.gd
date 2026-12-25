class_name GrimoireSync
extends Node
## Host-authoritative sync for the Grimoire, SpellAltars (3.0 s transcription), abyss
## float beacon (60 s before LOST + leaky_bucket unlock on night 1) and GuildContract
## values (M2.4, CONTRACTS 7.8). Never uses unreliable_ordered.
##
## Tree: OnlineWorld (online_world.tscn)
##       |- GreyboxArena, WizardPlayer, WizardCrew, Broom, Crates (contains Grimoire)
##       |- CrateSync, RescueSync
##       '- GrimoireSync (Node, after RescueSync)

var _altars: Array[SpellAltar] = []
var _grimoire_home: Vector3 = Vector3.ZERO
var _float: GrimoireFloat = GrimoireFloat.new()
var _transcribe: GrimoireTranscribe = GrimoireTranscribe.new()

@onready var _net: NetworkManagerNode = get_node(^"/root/NetworkManager")
@onready var _game: GameManagerNode = get_node(^"/root/GameManager")
@onready var _economy: EconomyManagerNode = get_node(^"/root/EconomyManager")
@onready var _arena: GreyboxArena = $"../GreyboxArena"
@onready var _crew: WizardCrew = $"../WizardCrew"
@onready var _wizard: WizardPlayer = $"../WizardPlayer"
@onready var _cargo: BroomCargo = $"../Broom/BroomCargo"
@onready var _winch: Winch = ($"../Broom" as Broom).get_winch()
@onready var _grimoire: Grimoire = $"../Crates/Grimoire"


func _ready() -> void:
	process_physics_priority = 4
	_arena.manages_grimoire = true
	if _grimoire != null:
		_grimoire_home = _grimoire.global_position
	_collect_altars()
	var reader: DiegeticReader = _wizard.get_node_or_null(^"DiegeticReader") as DiegeticReader
	if reader != null:
		reader.transcribe_intent.connect(_on_transcribe_intent)
	if not multiplayer.is_server():
		return
	_crew.guest_entered.connect(_on_guest_entered)
	_game.night_started.connect(_on_night_started)
	_game.phase_changed.connect(_on_contract_dirty)
	_economy.balance_changed.connect(_on_contract_dirty)
	_economy.quota_updated.connect(_on_quota_dirty)
	_broadcast_contract()


func _collect_altars() -> void:
	_altars.assign(get_tree().get_nodes_in_group(&"spell_altars"))


func _on_night_started(_c: int, _n: int) -> void:
	reset_for_night()
	_broadcast_contract()


func _on_contract_dirty(_v: Variant) -> void:
	_broadcast_contract()


func _on_quota_dirty(_paid: int, _target: int) -> void:
	_broadcast_contract()


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server() or _net.state == NetworkManagerNode.OFFLINE:
		return
	_tick_transcription(delta)
	_tick_float(delta)


func _on_transcribe_intent(altar: SpellAltar, active: bool) -> void:
	if _altars.is_empty():
		_collect_altars()
	var idx: int = _altars.find(altar)
	if idx >= 0:
		request_transcribe.rpc_id(NetworkManagerNode.HOST_ID, idx, active)


@rpc("any_peer", "call_local", "reliable")
func request_transcribe(altar_idx: int, active: bool) -> void:
	if not multiplayer.is_server():
		return
	var peer_id: int = multiplayer.get_remote_sender_id()
	if not active:
		if peer_id == _transcribe.active_peer \
				and (altar_idx == _transcribe.active_altar_idx or altar_idx < 0):
			_cancel_transcription()
		return
	if not _transcribe.can_transcribe(peer_id, altar_idx,
			GrimoireTranscribe.START_M, _altars, _grimoire, _game, _crew):
		return
	if _transcribe.active_altar_idx != altar_idx or _transcribe.active_peer != peer_id:
		_cancel_transcription()
		_transcribe.start(peer_id, altar_idx)
		_send_altar(altar_idx, false, 0.0)


func _tick_transcription(delta: float) -> void:
	var idx: int = _transcribe.active_altar_idx
	if idx < 0:
		return
	if not _transcribe.can_transcribe(_transcribe.active_peer, idx,
			GrimoireTranscribe.KEEP_M, _altars, _grimoire, _game, _crew):
		_cancel_transcription()
		return
	var ratio: float = _transcribe.advance(delta)
	if ratio >= 1.0:
		_complete_transcription(idx)
	else:
		_send_altar(idx, false, ratio)


func _complete_transcription(altar_idx: int) -> void:
	var altar: SpellAltar = _altars[altar_idx]
	_transcribe.clear()
	if altar.spell != null:
		_grimoire.add_entry(altar.spell, 1)
		_refresh_book_worth()
	altar.mark_spent()
	_send_altar(altar_idx, true, 1.0)
	_send_book(_grimoire.get_spell_ids(), _grimoire.charges)


func _cancel_transcription() -> void:
	var prev: int = _transcribe.clear()
	if prev >= 0 and prev < _altars.size():
		_altars[prev].set_channel_state(false, 0.0)
		_send_altar(prev, _altars[prev].spent, -1.0)


func _tick_float(delta: float) -> void:
	var held_or_stowed: bool = _grimoire != null and (
		CarryHands.on(_grimoire) != null or _cargo.holds(_grimoire))
	var on_winch: bool = _grimoire != null and _winch != null and _winch.get_load() == _grimoire
	if _float.tick(delta, _grimoire, held_or_stowed or on_winch, on_winch, _game, _economy):
		_send_float(_grimoire.float_state, _grimoire.float_left_s)


func reset_for_night() -> void:
	_cancel_transcription()
	_float.reset()
	for altar: SpellAltar in _altars:
		altar.reset_for_night()
	if _grimoire != null:
		_grimoire.reset_to(_grimoire_home)
	if multiplayer.is_server():
		if _grimoire != null:
			_send_book(_grimoire.get_spell_ids(), _grimoire.charges)
		_send_float(Grimoire.FloatState.NORMAL, Grimoire.FLOAT_DURATION_S)
		for idx: int in _altars.size():
			_send_altar(idx, false, -1.0)


@rpc("authority", "call_local", "reliable")
func share_altar(altar_idx: int, spent: bool, ratio: float) -> void:
	if _altars.is_empty():
		_collect_altars()
	if altar_idx < 0 or altar_idx >= _altars.size():
		return
	var altar: SpellAltar = _altars[altar_idx]
	if spent:
		altar.mark_spent()
	else:
		altar.set_channel_state(ratio >= 0.0, maxf(ratio, 0.0))


@rpc("authority", "call_local", "reliable")
func share_book(spell_ids: PackedStringArray, new_charges: PackedInt32Array) -> void:
	if _grimoire == null:
		return
	_grimoire.set_book(Grimoire.load_spells(spell_ids), new_charges)
	_refresh_book_worth()


@rpc("authority", "call_local", "reliable")
func share_float(state: int, left_s: float) -> void:
	if _grimoire != null:
		_grimoire.set_float_state(state as Grimoire.FloatState, left_s)


@rpc("authority", "call_local", "reliable")
func share_contract(cycle: int, night: int, phase: StringName, balance: int,
		quota: int, paid: int, fee: int) -> void:
	var reader: DiegeticReader = _wizard.get_node_or_null(^"DiegeticReader") as DiegeticReader
	if reader != null:
		reader.apply_contract_snapshot(cycle, night, phase, balance, quota, paid, fee)


func _refresh_book_worth() -> void:
	if _grimoire == null:
		return
	var syn: float = _economy.synergy_of(_grimoire.entries)
	var val: int = _economy.sale_value(_grimoire.entries)
	_grimoire.refresh_pages_text(syn, val)


func _live_guests() -> Array[int]:
	if _net.state == NetworkManagerNode.OFFLINE or not is_inside_tree():
		return []
	var peers: PackedInt32Array = multiplayer.get_peers()
	var live: Array[int] = []
	for guest: int in _crew.get_guests():
		if peers.has(guest):
			live.append(guest)
	return live


func _send_altar(idx: int, spent: bool, ratio: float) -> void:
	share_altar(idx, spent, ratio)
	for guest: int in _live_guests():
		share_altar.rpc_id(guest, idx, spent, ratio)


func _send_book(ids: PackedStringArray, new_charges: PackedInt32Array) -> void:
	share_book(ids, new_charges)
	for guest: int in _live_guests():
		share_book.rpc_id(guest, ids, new_charges)


func _send_float(state: int, left_s: float) -> void:
	share_float(state, left_s)
	for guest: int in _live_guests():
		share_float.rpc_id(guest, state, left_s)


func _broadcast_contract() -> void:
	share_contract(_game.cycle, _game.night, _game.phase, _economy.balance,
		_economy.quota, _economy.quota_covered(), _economy.inspection_fee())
	for guest: int in _live_guests():
		share_contract.rpc_id(guest, _game.cycle, _game.night, _game.phase,
			_economy.balance, _economy.quota, _economy.quota_covered(), _economy.inspection_fee())


func _on_guest_entered(guest: int) -> void:
	share_contract.rpc_id(guest, _game.cycle, _game.night, _game.phase, _economy.balance,
		_economy.quota, _economy.quota_covered(), _economy.inspection_fee())
	if _grimoire != null:
		share_book.rpc_id(guest, _grimoire.get_spell_ids(), _grimoire.charges)
		share_float.rpc_id(guest, _grimoire.float_state, _grimoire.float_left_s)
	for idx: int in _altars.size():
		if _altars[idx].spent:
			share_altar.rpc_id(guest, idx, true, 1.0)
