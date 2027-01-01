class_name EnemyProbe
extends SpellProbe
## SpellProbe for the checks of the enemies: also tells what each game shows of every enemy,
## by its number in EnemySync, of the nests of the night, and of the loose hats and beards, and
## which sounds of the enemies it has played.

const SOUNDS: Array[StringName] = [&"mannequin_step", &"mannequin_grab", &"rift_whisper"]

var _played: Dictionary[StringName, int] = {}


func _ready() -> void:
	super()
	get_node(^"/root/AudioManager").connect(&"sfx_played", func(id: StringName) -> void:
		if id in SOUNDS:
			_played[id] = _played.get(id, 0) + 1)


func enemies() -> EnemySync:
	return get_tree().current_scene.get_node(^"EnemySync") as EnemySync


func _observe() -> Dictionary:
	var report: Dictionary = super()
	var seen: Dictionary[int, Dictionary] = {}
	for enemy: BaseEnemy in enemies().find_children("*", "BaseEnemy", false, false):
		if enemy.is_queued_for_deletion():
			continue
		var aura: Node3D = enemy.get_node_or_null(^"SpellFloatAura") as Node3D
		seen[enemies().number_of(enemy)] = {
			"at": enemy.global_position,
			"moment": _moment_of(enemy),
			"kind": enemy.kind,
			"state": enemy.state,
			"floats": aura != null and aura.is_visible_in_tree(),
		}
	report["enemies"] = seen
	report["nests"] = get_tree().current_scene.get_node(^"NightEnemies").get_children().map(
			func(nest: Node3D) -> Vector3: return nest.global_position)
	report["loose"] = _loose_pieces()
	report["enemy_sounds"] = _played
	return report


## The time on the host's clock of what this game shows of it now: a guest's lags behind.
func _moment_of(enemy: BaseEnemy) -> float:
	var now: float = crew().get_clock()
	return now if multiplayer.is_server() else enemy._buffer.sample(now, 0.0).time


## Where each game has the ones that are off a head, by whose they are: "2 hat".
func _loose_pieces() -> Dictionary[String, Vector3]:
	var found: Dictionary[String, Vector3] = {}
	for wizard_body: Node in get_tree().get_nodes_in_group(&"players"):
		for slot: StringName in PigeonClaws.SLOTS:
			var piece: DetachedProp = (wizard_body.get_node(^"WizardCosmetics") as WizardCosmetics).loose_piece(slot)
			if piece != null:
				found["%d %s" % [_slot_shown(wizard_body) + 1, slot]] = piece.global_position
	return found


## Of that enemy, in each game. Null where there is none.
func all_show_of(number: int, what: String) -> Array:
	return all_show("enemies").map(func(seen: Dictionary) -> Variant:
		return (seen.get(number, {}) as Dictionary).get(what))


## Turns the head of that game's wizard, and not the camera.
@rpc("authority", "call_local", "reliable")
func turn_to(there: Vector3) -> void:
	var way: Vector3 = there - wizard().global_position
	wizard().facing_yaw = atan2(-way.x, -way.z)
