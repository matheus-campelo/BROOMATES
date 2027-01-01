class_name RescueNews
extends RefCounted
## What this screen says, plays and shows about falls, its own player's and the
## friends'. RescueSync tells it what happened.

## What a rescue says in place of its price when the player trains alone.
const FREE: String = "grátis no treino"
const HELP: SignalData = preload("res://data/signals/help.tres")

var _audio: AudioManagerNode = null
var _vfx: VfxDirector = null
var _signals: ArenaSignals = null
var _arena: GreyboxArena = null
var _wizard: WizardPlayer = null
var _hud: PlayerHud = null


func _init(world: Node) -> void:
	_audio = world.get_node(^"/root/AudioManager") as AudioManagerNode
	_vfx = world.get_node(^"VfxDirector") as VfxDirector
	_signals = world.get_node(^"ArenaSignals") as ArenaSignals
	_arena = world.get_node(^"GreyboxArena") as GreyboxArena
	_wizard = world.get_node(^"WizardPlayer") as WizardPlayer
	_hud = _wizard.get_node(^"PlayerHud") as PlayerHud


## A wizard's fall came to something else. Null for one not heard of yet.
func announce(wizard: CharacterBody3D, before: RescueSync.Fall, fall: RescueSync.Fall,
		price: int) -> void:
	if wizard == null:
		return
	match fall:
		RescueSync.Fall.GLIDING:
			if before != RescueSync.Fall.NONE:
				return  # let go by the winch, and falling again
			_audio.play_at(&"chute_open", wizard.global_position)
			if wizard != _wizard:
				_hud.show_news(tr("%s caiu · mire o guincho no chapéu") % _name_of(wizard))
		RescueSync.Fall.HOISTED:
			_hud.show_news(tr("%s: içado de graça") % _name_of(wizard))
		RescueSync.Fall.RESCUED:
			var words: String = tr("%s: resgate %s") % [_name_of(wizard),
					tr("de −%d moedas") % price if price > 0 else tr(FREE)]
			var left: RigidBody3D = CarryHands.of(wizard).get_held_body()
			if left is Grimoire:
				words += tr(" · o Grimório ficou para trás")
			elif left != null:
				words += tr(" · a carga ficou para trás, −%d%%") % roundi(RescueSync.ITEM_LOSS * 100.0)
			_hud.show_news(words)


func call_out(wizard: CharacterBody3D) -> void:
	if wizard == null:
		return
	_signals.show_signal(wizard, HELP)
	_audio.play_at(&"ping_call", wizard.global_position)
	_vfx.play_ring_glow_at(WinchAim.hook_point(wizard), 1.2)
	if wizard != _wizard:
		_hud.show_news(tr("%s está chamando · mire o guincho no chapéu") % _name_of(wizard))
	else:
		_hud.show_news(tr("Você chamou os amigos"))


## The lines under the player's own fall, and the dark at the end of it.
func tell_faller(fall: RescueSync.Fall, seconds: float, price: int) -> void:
	var left_s: int = ceili(RescueSync.RESCUE_SEC - seconds)
	var lines: PackedStringArray = ["", ""]
	match fall:
		RescueSync.Fall.GLIDING when price > 0:
			lines = [tr("[{ping_wheel}] Chamar os amigos · o guincho te iça de graça"),
					tr("Sem guincho, resgate em %d s por %d moedas") % [left_s, price]]
		RescueSync.Fall.HOOKED:
			lines = [tr("O guincho te pegou · içar é de graça"), ""]
		RescueSync.Fall.GLIDING, RescueSync.Fall.LOST:
			lines = [tr("Resgate em %d s · %s") % [
					left_s, tr("−%d moedas") % price if price > 0 else tr(FREE)], ""]
	(_arena.prompts as CrewPrompts).fall_lines = lines
	_hud.set_darkness(inverse_lerp(RescueSync.GLIDE_SEC, RescueSync.RESCUE_SEC, seconds)
			if fall == RescueSync.Fall.LOST else 0.0)


func _name_of(wizard: CharacterBody3D) -> String:
	return (wizard as RemoteWizard).title() if wizard is RemoteWizard \
			else String(TranslationServer.translate("Você"))
