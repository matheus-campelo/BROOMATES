class_name GrimoireTranscribe
extends RefCounted
## Host-side state machine for SpellAltar transcription (3.0 s channel). Validates reach,
## phase, holding Grimoire, and altar state. Used by GrimoireSync.

const START_M: float = 2.8
const KEEP_M: float = 3.2

var active_peer: int = 0
var active_altar_idx: int = -1
var elapsed_s: float = 0.0


func can_transcribe(peer_id: int, altar_idx: int, max_dist: float,
		altars: Array[SpellAltar], grimoire: Grimoire,
		game: GameManagerNode, crew: WizardCrew) -> bool:
	if altar_idx < 0 or altar_idx >= altars.size() or grimoire == null:
		return false
	if grimoire.float_state != Grimoire.FloatState.NORMAL:
		return false
	if altars[altar_idx].spent:
		return false
	var is_solo_training: bool = (
		game.phase == GameManagerNode.PREPARATION and crew.get_guests().is_empty())
	if game.phase != GameManagerNode.EXPEDITION and not is_solo_training:
		return false
	var wizard: CharacterBody3D = crew.wizard_of(peer_id)
	if wizard == null or SeatController.of(wizard).is_seated() \
			or bool(wizard.call(&"is_tumbled")):
		return false
	if CarryHands.of(wizard).get_held_body() != grimoire:
		return false
	return wizard.global_position.distance_to(altars[altar_idx].global_position) <= max_dist


func start(peer_id: int, altar_idx: int) -> void:
	active_peer = peer_id
	active_altar_idx = altar_idx
	elapsed_s = 0.0


func clear() -> int:
	var prev: int = active_altar_idx
	active_peer = 0
	active_altar_idx = -1
	elapsed_s = 0.0
	return prev


## Returns ratio in [0.0, 1.0], or -1.0 if nothing is active.
func advance(delta: float) -> float:
	if active_altar_idx < 0:
		return -1.0
	elapsed_s += delta
	return clampf(elapsed_s / SpellAltar.CHANNEL_DURATION_S, 0.0, 1.0)
