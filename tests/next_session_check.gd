extends "res://tests/hub_terminals_check.gd" # seconds: 38 # green: ^NEXT SESSION SUMMARY: [1-9][0-9]* passed, 0 failed
## The host closes the game and opens it another day, and two guests come back in the other
## order: each wears what they wore, whatever became of it that night, and can lose it again.
## Intent: docs/PROGRESS.md M3.11 ("cosméticos persistem no save (§8), voam no tombo") for
## guests too, and docs/CONTRACTS.md 7.11 and 8: by who they are, in the save of the host.
## Run: godot --headless --path . --script res://tests/next_session_check.gd

const OWN: Array = ["own", "own"]
const DRESSED: Array = ["TrafficCone", "CurledMoustache"]
const OFF: Array = ["", ""]

var _folder: String = "user://next_session_check_%d" % OS.get_process_id()
var _path: String = _folder.path_join("save.json")
var _is_another_day: bool = false


func _play() -> void:
	DirAccess.make_dir_absolute(_folder)
	var save: SaveManagerNode = _open_save()
	_economy = root.get_node(^"EconomyManager") as EconomyManagerNode
	for id: StringName in [&"traffic_cone", &"curled_moustache"]:
		_economy.unlock_cosmetic(id)
	await _enter_with(3)
	for id: StringName in [&"traffic_cone", &"curled_moustache"]:
		await _stand_before(BUYER, id)
		await _tap(BUYER, KEY_E)
	await _all_worn([OWN, DRESSED, OWN], "one of the two guests dresses at the mirror")
	await _loses_both(BUYER)
	await _all_worn([OWN, OFF, OWN], "and has lost it all when the night ends")
	await _close_room()
	save.free()
	_forget()
	save = _open_save()
	_is_another_day = true
	_net.create_room()
	await _enter_with(3)
	await _all_worn([OWN, OWN, DRESSED],
			"another day, in another place of the room, that guest comes dressed and the other as before")
	await _loses_both(LATE)
	await _all_worn([OWN, OWN, OFF], "a tumble takes it off again")
	await _close_room()
	save.free()
	_equal(SaveFile.read(_path)["cosmetics_of_guests"].values(),
			[{"hat": "traffic_cone", "beard": "curled_moustache"}], "and in the save it is still theirs")
	for file: String in DirAccess.get_files_at(_folder):
		DirAccess.remove_absolute(_folder.path_join(file))
	DirAccess.remove_absolute(_folder)
	_finish("NEXT SESSION")


## The game's own does nothing in a check, so that nobody's progress is at risk.
func _open_save() -> SaveManagerNode:
	var save: SaveManagerNode = SaveManagerNode.new()
	save.path = _path
	root.add_child(save)
	return save


## All that a game which opens again does not know until it reads the save.
func _forget() -> void:
	_economy.cosmetics_unlocked.clear()
	_economy.looks_of_guests.clear()


func _loses_both(slot: int) -> void:
	_put(slot, YARD)
	await _until(func() -> bool: return _hub.own_place(slot).distance_to(YARD) < 0.3)
	_hub.tumble.rpc_id(_net.peer_at(slot))


## Another day the two guests come in the other order.
func _arguments_of(slot: int) -> PackedStringArray:
	return super(3 - slot if _is_another_day else slot)
