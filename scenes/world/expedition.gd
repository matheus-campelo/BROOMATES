class_name Expedition
extends Node
## The trip of the night: the group leaves the home island, moors at the other one, and
## comes back before the Arcane Storm (GDD 2.1 and 2.2). Where the broom moored last is
## home to everybody: whoever is elsewhere is brought along, and whatever falls on the
## way comes back there, so the group is never split.
##
## Tree: OnlineWorld (online_world.tscn)
##       |- GreyboxArena (the training yard), WizardPlayer, WizardCrew, Broom, BroomSync
##       |- HubIsland (Haven), Route > Island (Haven)
##       '- Expedition (Node, after all of them)

## Alone there is only the free training (GDD 3.6).
const MIN_CREW: int = 2
const URGENT_S: float = 60.0

@onready var _net: NetworkManagerNode = get_node(^"/root/NetworkManager")
@onready var _game: GameManagerNode = get_node(^"/root/GameManager")
@onready var _audio: AudioManagerNode = get_node(^"/root/AudioManager")
@onready var _arena: GreyboxArena = $"../GreyboxArena"
@onready var _crew: WizardCrew = $"../WizardCrew"
@onready var _broom: Broom = $"../Broom"
@onready var _sync: BroomSync = $"../BroomSync"
@onready var _hud: PlayerHud = $"../WizardPlayer/PlayerHud"
@onready var _hub: Haven = $"../HubIsland"
@onready var _route: Route = $"../Route"
@onready var _moored: Haven = _hub


func _ready() -> void:
	process_physics_priority = 3  # after BroomSync has moved the broom
	_open_the_way()
	_route.ring_passed.connect(func(index: int, body: Node3D) -> void:
		_arena.ring_passed.emit(_arena.get_ring_count() + index, body))
	# Each takeoff is a new crossing, after one that turned back halfway too.
	_broom.anchor_released.connect(func() -> void: _route.light_rings(_moored != _hub))
	_game.storm_timer_updated.connect(_show_storm)
	_game.storm_expired.connect(_sound_the_storm)
	# After the route's own, which gives the night its island.
	_game.phase_changed.connect(_open_the_way.unbind(1))
	_game.phase_changed.connect(_show_errand.unbind(1))
	_crew.guest_entered.connect(_game.tell_storm)
	_show_errand()  # a guest may hear of the night before this world is there


func _physics_process(_delta: float) -> void:
	var here: Haven = _haven_here()
	if here != null and here != _moored:
		_moor(here)
	elif multiplayer.is_server() and _moored == _hub and not _hub.holds(_broom.global_position):
		_leave()


## Between the home island and the one of this night, nothing is brought back.
func _open_the_way() -> void:
	_arena.reach = _hub.get_reach().merge(_route.island.get_reach())


## Where the broom is anchored, or null in flight.
func _haven_here() -> Haven:
	if _broom.is_anchored():
		for haven: Haven in [_hub, _route.island]:
			if haven.holds(_broom.global_position):
				return haven
	return null


## Nobody to leave with, and nothing to pay for.
func is_free_training() -> bool:
	return (not _net.local_training and _game.phase == GameManagerNode.PREPARATION
			and _crew.get_guests().size() + 1 < MIN_CREW)


## A crossing that turns back halfway spends no night: only mooring at the island and
## then at home does. Whoever is left alone in the middle of a night may go on.
func _leave() -> void:
	if is_free_training():
		_arena.queue_return(_broom)
		_sync.refuse(&"expedition_needs_crew")
	elif _game.phase == GameManagerNode.SETTLEMENT:
		_arena.queue_return(_broom)
		_sync.refuse(&"sale_open")
		for guest: int in _crew.get_guests():
			_sync.refuse.rpc_id(guest, &"sale_open")
	else:
		_game.depart()


## What is left to do at home before the next night.
func _show_errand() -> void:
	if _moored == _hub:
		_hud.set_objective(tr("Fechem a venda no balcão da Guilda")
				if _game.phase == GameManagerNode.SETTLEMENT else "")


func _moor(here: Haven) -> void:
	_moored = here
	_arena.return_to(here.points)
	_route.light_rings(here != _hub)
	_show_errand()
	if not multiplayer.is_server():
		return
	for slot: int in NetworkManagerNode.MAX_PLAYERS:
		var wizard: CharacterBody3D = _crew.wizard_at(slot)
		if wizard != null and not here.holds(wizard.global_position):
			_arena.place(wizard, _arena.get_spawn_point(slot), BodySnapshot.Move.LAID_OUT)
	if here != _hub:
		_game.call_storm(_route.data.raid_s)
	else:
		_game.come_home()


func _sound_the_storm() -> void:
	_audio.play_ui(&"arcane_horn", 1.0, 0.55)


func _show_storm(seconds_left: float) -> void:
	if _haven_here() == _hub:
		return  # the last second told before the landing
	var whole: int = int(seconds_left)
	_hud.set_objective(tr("A tempestade chegou. Fujam na vassoura! Só a luz atrasa a Sombra.") if whole == 0
			else tr("Tempestade Arcana em %d:%02d") % [whole / 60, whole % 60],
			seconds_left <= URGENT_S)
