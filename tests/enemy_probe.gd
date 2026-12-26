class_name EnemyProbe
extends SpellProbe
## SpellProbe for the checks of the enemies: also tells what each game shows of every enemy,
## by its number in EnemySync, of the nests of the night, and of the loose hats and beards.


func enemies() -> EnemySync:
	return get_tree().current_scene.get_node(^"EnemySync") as EnemySync


func _observe() -> Dictionary:
	var report: Dictionary = super()
	var seen: Dictionary[int, Dictionary] = {}
	for node: Node in get_tree().get_nodes_in_group(BaseEnemy.GROUP):
		if node.is_queued_for_deletion():
			continue
		var enemy: BaseEnemy = node as BaseEnemy
		var aura: Node3D = enemy.get_node_or_null(^"SpellFloatAura") as Node3D
		seen[enemies().number_of(enemy)] = {
			"at": enemy.global_position,
			"kind": enemy.kind,
			"state": enemy.state,
			"floats": aura != null and aura.is_visible_in_tree(),
		}
	report["enemies"] = seen
	report["nests"] = get_tree().current_scene.get_node(^"NightEnemies").get_children().map(
			func(nest: Node3D) -> Vector3: return nest.global_position)
	report["loose"] = _loose_pieces()
	return report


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
