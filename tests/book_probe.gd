class_name BookProbe
extends WinchProbe
## WinchProbe for grimoire_check: also tells what each game shows of the book, of the
## altars, of the contract in anybody's hands and of the hats that the group earned.

## How an altar looks.
const SPENT: String = "broken and out"
const WHOLE: String = "whole and lit"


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
		"channels": altars.map(_shown_by),
		"crystals": altars.map(_crystal_of),
		"unlocked": (get_node(^"/root/EconomyManager") as EconomyManagerNode).cosmetics_unlocked,
		"paused": get_tree().paused,
	})
	return report


## What of a copy is seen and heard at that altar.
func _shown_by(altar: Node) -> String:
	var signs: PackedStringArray = []
	if (altar.get_node(^"Model/Beam") as Node3D).visible:
		signs.append("light")
	if (altar.get_node(^"AltarChannel") as AltarChannel).is_playing():
		signs.append("energy")
	if altar.find_children("*", "AudioStreamPlayer3D", true, false).any(
			func(sound: AudioStreamPlayer3D) -> bool: return sound.playing):
		signs.append("sound")
	return " ".join(signs)


## The crystal and the runes tell the same story, or the altar is neither.
func _crystal_of(altar: Node) -> String:
	var model: Node = altar.get_node(^"Model")
	var is_whole: bool = (model.get_node(^"Crystal") as Node3D).visible
	var is_broken: bool = (model.get_node(^"Husk") as Node3D).visible
	var out: int = ["rune_glow", "RuneRing"].filter(func(rune: String) -> bool:
		return (model.get_node(rune) as MeshInstance3D).material_override == SpellAltar.COLD).size()
	if is_broken and not is_whole and out == 2:
		return SPENT
	return WHOLE if is_whole and not is_broken and out == 0 else "neither"


## Of the falls in that player's game, which throws them its own way.
@rpc("authority", "call_local", "reliable")
func put_aside_hats_and_beards(there: Vector3) -> void:
	for piece: Node in get_tree().get_nodes_in_group(&"detached_cosmetic"):
		_arena.place(piece as RigidBody3D, there, BodySnapshot.Move.LAID_OUT)


## What a changed game could send to fill the book or the group's purse.
@rpc("authority", "call_remote", "reliable")
func cheat_at_book(victim: int) -> void:
	var world: Node = get_tree().current_scene
	var game: GameManagerNode = get_node(^"/root/GameManager") as GameManagerNode
	for target: int in [NetworkManagerNode.HOST_ID, victim]:
		(world.get_node(^"GrimoireSync") as GrimoireSync).share_book.rpc_id(
				target, PackedInt32Array([0, 1, 2, 3, 4]), -1, Grimoire.LOST)
		game.share_night.rpc_id(target, 4, 3, 9, 1, GameManagerNode.SETTLEMENT, 99999, 1,
				&"turbo_broom")
