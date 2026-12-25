class_name GrimoireFloat
extends RefCounted
## Tracks a dropped Grimoire floating above the abyss for 60 s before marking it LOST
## (and unlocking leaky_bucket on Cycle 1, Night 1). Used by GrimoireSync on the host.

const LEAKY_BUCKET_ID: StringName = &"leaky_bucket"

var _last_sent_s: int = -1


## Advances float state on the host. Returns true when state/timer changed enough to sync.
func tick(delta: float, grimoire: Grimoire, is_secured: bool, unfreeze_on_rescue: bool,
		game: GameManagerNode, economy: EconomyManagerNode) -> bool:
	if grimoire == null or grimoire.float_state == Grimoire.FloatState.LOST:
		return false
	if grimoire.float_state == Grimoire.FloatState.NORMAL:
		if not is_secured and grimoire.global_position.y < GreyboxArena.ABYSS_Y:
			grimoire.freeze = true
			grimoire.linear_velocity = Vector3.ZERO
			grimoire.angular_velocity = Vector3.ZERO
			grimoire.global_position.y = Grimoire.FLOAT_SURFACE_Y
			grimoire.teleports = (grimoire.teleports + 1) % 256
			grimoire.set_float_state(Grimoire.FloatState.FLOATING, Grimoire.FLOAT_DURATION_S)
			_last_sent_s = ceili(Grimoire.FLOAT_DURATION_S)
			return true
		return false
	if is_secured:
		_last_sent_s = -1
		if unfreeze_on_rescue:
			grimoire.freeze = false
		grimoire.set_float_state(Grimoire.FloatState.NORMAL, Grimoire.FLOAT_DURATION_S)
		return true
	var left_s: float = maxf(0.0, grimoire.float_left_s - delta)
	grimoire.set_float_state(Grimoire.FloatState.FLOATING, left_s)
	if left_s <= 0.0:
		grimoire.set_float_state(Grimoire.FloatState.LOST, 0.0)
		if game.cycle == 1 and game.night == 1:
			economy.unlock_cosmetic(LEAKY_BUCKET_ID)
		return true
	if ceili(left_s) != _last_sent_s:
		_last_sent_s = ceili(left_s)
		return true
	return false


func reset() -> void:
	_last_sent_s = -1
