class_name BookProbe
extends WinchProbe
## WinchProbe for grimoire_check: also tells what each game shows of the book, of the
## altars and of the contract in anybody's hands, and presses a gamepad there.


func _observe() -> Dictionary:
	var report: Dictionary = super()
	var book: Node3D = crate(BOOK)
	var clock: Label3D = book.get_node(^"Rescue/Clock") as Label3D
	var altars: Array[Node] = get_tree().get_nodes_in_group(SpellAltar.GROUP)
	var contracts: Dictionary[int, Array] = {}
	var readers: Array[int] = []
	for body: Node in get_tree().get_nodes_in_group(&"players"):
		var hands: CarryHands = CarryHands.of(body)
		var contract: Node3D = hands.get_node(^"GuildContract") as Node3D
		if contract.visible:
			contracts[_slot_shown(body)] = ["Night", "Coins", "Sum"].map(func(what: String) -> String:
				return (contract.get_node("Sheet/" + what) as Label3D).text)
		if hands.raised.page == RaisedPage.Page.BOOK:
			readers.append(_slot_shown(body))
	report.merge({
		"contracts": contracts,
		"readers": readers,
		"page": (book.get_node(^"Halves/Left/Page") as Label3D).text,
		"book_there": book.is_visible_in_tree(),
		"clock": clock.text if clock.is_visible_in_tree() else "",
		"altars": altars.map(func(altar: SpellAltar) -> int: return altar.state),
		"channels": range(altars.size()).filter(func(index: int) -> bool:
			return _is_channelling(altars[index])),
		"paused": get_tree().paused,
	})
	return report


## With its light and its sound.
func _is_channelling(altar: Node) -> bool:
	return (altar.get_node(^"Beam") as Node3D).visible \
			and altar.find_children("*", "AudioStreamPlayer3D", true, false).any(
			func(sound: AudioStreamPlayer3D) -> bool: return sound.playing)


@rpc("authority", "call_local", "reliable")
func press_pad(button: JoyButton, down: bool) -> void:
	RoomCheck.press_pad(button, down)


## What a changed game could send to fill the book or the group's purse.
@rpc("authority", "call_remote", "reliable")
func cheat_at_book(victim: int) -> void:
	var world: Node = get_tree().current_scene
	var game: GameManagerNode = get_node(^"/root/GameManager") as GameManagerNode
	for target: int in [NetworkManagerNode.HOST_ID, victim]:
		(world.get_node(^"GrimoireSync") as GrimoireSync).share_book.rpc_id(
				target, PackedInt32Array([0, 1, 2, 3, 4]), -1, Grimoire.LOST)
		game.share_night.rpc_id(target, 4, 3, GameManagerNode.SETTLEMENT, 99999, 1)
