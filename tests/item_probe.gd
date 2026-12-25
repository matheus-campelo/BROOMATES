class_name ItemProbe
extends SaleProbe
## SaleProbe for dual_use_check: also tells whose hands the loot is in, what each game
## shows of the items that are on, and the shutter of the shop.

const DRAWER_OUT_M: float = 0.02

var _has_rattled: bool = false


func door() -> PowerDoor:
	return get_tree().current_scene.find_children("PowerDoor", "PowerDoor", true, false)[0] as PowerDoor


func _observe() -> Dictionary:
	var report: Dictionary = super()
	var signs: Array[String] = []
	for item: LootItem in loot():
		var use: Node = item.find_child("Use", true, false)
		if use is ToasterGlow and (use.get_node(^"Light") as Light3D).is_visible_in_tree():
			signs.append("light")
		elif use is ExtinguisherJet and (use.get_node(^"Foam/Foam") as GPUParticles3D).emitting:
			signs.append("foam")
		elif use is GeneratorMotor and use.find_children("*", "AudioStreamPlayer3D", true, false).any(
				func(sound: AudioStreamPlayer3D) -> bool: return sound.playing):
			signs.append("hum")
		elif use is RegisterDrawer:
			_has_rattled = _has_rattled or (use.get_node(^"Drawer") as Node3D).position.z > DRAWER_OUT_M
	var shutter: Node3D = door().get_node(^"Shutter") as Node3D
	report.merge({
		"carriers": loot().map(_carriers_shown),
		"signs": signs,
		"rattled": _has_rattled,
		"door": "open" if door().is_open() else "shut" if is_zero_approx(shutter.position.y) else "moving",
		"load": [broom().get_cargo().get_total_kg(), broom().get_cargo().get_lateral_m()],
	})
	return report


## The slots of whoever has it, the one who took it first.
func _carriers_shown(item: LootItem) -> Array[int]:
	var carriers: Array[int] = []
	carriers.append_array([_holder_shown(item), _helper_shown(item)].filter(
			func(slot: int) -> bool: return slot >= 0))
	return carriers


## Every use of every piece, from hands that have none of them.
@rpc("authority", "call_remote", "reliable")
func cheat_at_items() -> void:
	var crates: CrateSync = get_tree().current_scene.get_node(^"CrateSync") as CrateSync
	for index: int in crates.get_node(^"../Crates").get_child_count():
		crates.request_hands.rpc_id(NetworkManagerNode.HOST_ID, PlayerHands.Act.USE, index, Vector3.FORWARD, 1.0)
