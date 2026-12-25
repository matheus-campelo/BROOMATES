class_name SpellProbe
extends BookProbe
## BookProbe for spells_check: also tells who floats and what the caster's ring is on in
## each game, and casts there with a mouse, a gamepad or a changed game.

const NOTHING: String = "nothing"


func _observe() -> Dictionary:
	var report: Dictionary = super()
	var world: Node = get_tree().current_scene
	var ring: AimRing = world.get_node(^"SpellSync/SpellSight") as AimRing
	report.merge({
		"floating": get_tree().get_nodes_in_group(&"players").filter(func(body: Node) -> bool:
			var aura: Node3D = body.get_node_or_null(^"SpellFloatAura") as Node3D
			return aura != null and aura.is_visible_in_tree()).map(_slot_shown),
		"marked": _name_of(ring.target) if ring.is_visible_in_tree() else NOTHING,
	})
	return report


func _name_of(body: Node) -> String:
	return str(body.name) if body is SharedCrate else "Aprendiz %d" % (_slot_shown(body) + 1)


@rpc("authority", "call_local", "reliable")
func right_click() -> void:
	RoomCheck.press_mouse(MOUSE_BUTTON_RIGHT, true)
	await get_tree().create_timer(0.1).timeout
	RoomCheck.press_mouse(MOUSE_BUTTON_RIGHT, false)


@rpc("authority", "call_local", "reliable")
func pull_trigger() -> void:
	RoomCheck.press_trigger(1.0)
	await get_tree().create_timer(0.1).timeout
	RoomCheck.press_trigger(0.0)


## What a changed game could ask for: spells that do not exist, aims that are no aim and,
## from a seat of the broom, a real one.
@rpc("authority", "call_remote", "reliable")
func cast_anyway() -> void:
	var spells: SpellSync = get_tree().current_scene.get_node(^"SpellSync") as SpellSync
	for spell: int in [-1, 99, 0, 1, 2]:
		spells.request_cast.rpc_id(NetworkManagerNode.HOST_ID, spell, Vector3.FORWARD)
	for aim: Vector3 in [Vector3(NAN, 0.0, 0.0), Vector3(INF, 0.0, 0.0)]:
		spells.request_cast.rpc_id(NetworkManagerNode.HOST_ID, 2, aim)


## What only the host may tell.
@rpc("authority", "call_remote", "reliable")
func cheat_at_spells(victim: int) -> void:
	var spells: SpellSync = get_tree().current_scene.get_node(^"SpellSync") as SpellSync
	for target: int in [NetworkManagerNode.HOST_ID, victim]:
		spells.share_charges.rpc_id(target, PackedInt32Array([9, 9, 9]))
		spells.show_cast.rpc_id(target, 2, 0, Vector3.ZERO, Vector3.ZERO, 0)
