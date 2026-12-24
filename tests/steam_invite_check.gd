extends MenuCheck
## Invites from the player's side: calling friends from the lobby, and accepting
## one in the menu, in the arena and inside another room. Steam is not here: a
## friends list and rooms over ENet stand in for it, so what Steam itself does
## is only proved with real accounts (docs/CONTRACTS.md 7.1).
## Intent: docs/PROGRESS.md M1.6 "com convite via overlay/amigos como fluxo
## principal", AGENTS.md 2 "Gamepad com paridade", and a friend already in the room is
## not one to call (M1.7).
## Run: godot --headless --path . --script res://tests/steam_invite_check.gd

const ARENA_PATH: String = "res://scenes/main/game_world.tscn"
## The highest account number there is: an invite to it has to be heard too.
const ANA: int = 76561202255233023
const BIA: int = 76561197960265731
const CAIO: int = 76561197960265738

var _mine: NetworkManagerNode
var _friend: NetworkManagerNode
var _steam: FriendsOverLan = FriendsOverLan.new(_port)


class FriendsOverLan extends EnetTransport:
	var friends: Dictionary[int, String] = {}
	var invited: Array[int] = []
	var refuses: bool = false

	## Not the friend's port, two rooms have to exist on this computer: 0 is any
	## free one.
	func open_room(max_guests: int) -> MultiplayerPeer:
		return EnetTransport.new(0).open_room(max_guests)

	## As with Steam, everyone in the room knows whose account it is.
	func person_of(_peer: MultiplayerPeer, _peer_id: int, shown: String) -> String:
		return shown

	func uses_invites() -> bool:
		return true

	func online_friends() -> Dictionary[int, String]:
		return friends

	func invite(friend_id: int) -> bool:
		invited.append(friend_id)
		return not refuses


func _run() -> void:
	_mine = root.get_node(^"NetworkManager") as NetworkManagerNode
	_mine.transport = _steam
	_friend = _new_game(_port)
	_only_our_own_invites_count()
	change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene")))
	await _until_menu()
	await _call_friends_from_the_lobby()
	await _friends_in_the_room_are_not_called()
	await _accept_in_the_menu()
	await _give_up_searching()
	await _accept_inside_another_room()
	await _accept_in_the_arena()
	await _accept_while_the_arena_opens()
	await _accept_while_an_arena_loads(_start_training)
	await _accept_while_an_arena_loads(_start_match)
	await _accept_during_a_match()
	_finish("INVITE")


## The event is Steam's own signal. The test app is shared, so another game can
## send any text through it.
func _only_our_own_invites_count() -> void:
	var transport: SteamTransport = SteamTransport.new()
	var heard: Array[String] = []
	transport.invite_accepted.connect(func(address: String) -> void: heard.append(address))
	Steam.join_game_requested.emit(ANA, str(ANA))
	Steam.join_game_requested.emit(ANA, "+connect 203.0.113.7:27015")
	_equal(heard, [str(ANA)], "only an invite to a room of this game is heard")
	transport.connect_to_room(str(ANA))
	Steam.join_game_requested.emit(BIA, str(ANA))
	_equal(heard, [str(ANA)], "an invite to the room the player is already in changes nothing")


func _call_friends_from_the_lobby() -> void:
	_steam.friends = {ANA: "Ana", CAIO: "Caio"}
	_push_pad(JOY_BUTTON_A)
	_equal([_friends(), _caption()], [["Ana", "Caio"], "Convidar amigos"], "the friends online are there")
	_equal(_shown("Screen/Hud/Room"), false, "no address to type")
	# The focus moves by position on screen, and those are set at the frame's end.
	await _until(func() -> bool: return _friend_button(1).position.x > 0.0)
	_push_pad(JOY_BUTTON_DPAD_RIGHT)
	_push_pad(JOY_BUTTON_A)
	_push_pad(JOY_BUTTON_A)
	_equal([_steam.invited, _friends()], [[CAIO], ["Ana", "Convite enviado"]],
			"the gamepad invites the friend it points at, once")
	_steam.friends = {ANA: "Ana", BIA: "Bia", CAIO: "Caio"}
	await _until(func() -> bool: return _friends() == ["Ana", "Bia", "Caio"])
	_equal(_friends(), ["Ana", "Bia", "Caio"], "a friend who comes online shows up in place")
	_equal(_focused_text(), "Caio", "and the choice stays where it was")
	_steam.friends = {ANA: "Ana", BIA: "Bia"}
	await _until(func() -> bool: return _friends() == ["Ana", "Bia"])
	_equal(_focused_text(), "Bia", "the choice moves on when that friend leaves")
	_steam.refuses = true
	_push_key(KEY_ENTER)
	_equal(_friends(), ["Ana", "Não foi enviado"], "an invite Steam refuses says so")
	_steam.friends = {}
	await _until(func() -> bool: return _friends().is_empty())
	_equal([_caption(), _focused()], ["Nenhum amigo online na Steam", "LeaveButton"], "nobody online")
	_push_pad(JOY_BUTTON_B)
	await _until_menu()


func _friends_in_the_room_are_not_called() -> void:
	_steam.friends = {ANA: "Ana", CAIO: "Caio"}
	_push_pad(JOY_BUTTON_A)
	var room: ENetMultiplayerPeer = _mine.multiplayer.multiplayer_peer as ENetMultiplayerPeer
	var caio: NetworkManagerNode = _new_game(room.host.get_local_port(), str(CAIO))
	caio.join_room(LOCALHOST)
	await _until(func() -> bool: return _friends() == ["Ana"])
	_equal(_friends(), ["Ana"], "a friend who enters leaves the row at once")
	_steam.friends = {CAIO: "Caio"}
	await _until(func() -> bool: return _friends().is_empty())
	_equal(_caption(), "Os amigos online já estão aqui", "with every friend in, it says so")
	_close_games([caio])
	await _until(func() -> bool: return _friends() == ["Caio"])
	_equal(_friends(), ["Caio"], "and who leaves the room can be called again")
	_push_pad(JOY_BUTTON_B)
	await _until_menu()


func _accept_in_the_menu() -> void:
	_equal(_shown("Screen/Menu/Column/JoinButton"), false, "the menu asks for no address")
	_friend.create_room()
	_steam.invite_accepted.emit(LOCALHOST)
	_equal([_status(), _focused()], ["Procurando a sala...", "EnterButton"], "the menu searches")
	await _until(func() -> bool: return _names() == ["Aprendiz 1", "Você", "", ""])
	_equal(_names(), ["Aprendiz 1", "Você", "", ""], "and enters the friend's lobby")
	_equal(_shown("Screen/Hud/Invites"), true, "a guest can call friends too")
	_friend.leave_room()
	await _until_menu()
	_equal([_status(), _shown("Screen/Menu/Column/JoinButton")], ["O anfitrião fechou a sala.", false],
			"the menu says why it ended")


func _give_up_searching() -> void:
	_steam.invite_accepted.emit(LOCALHOST)
	_push_pad(JOY_BUTTON_B)
	_equal([_mine.state, _status(), _focused()], [&"offline", "", "CreateButton"], "B stops the search")
	_steam.join_timeout_sec = 0.3
	_steam.invite_accepted.emit(LOCALHOST)
	await _until(func() -> bool: return _mine.state == &"offline")
	_equal([_status(), _focused()], ["Essa sala não respondeu.", "CreateButton"],
			"an invite to a room already closed says so")
	_steam.join_timeout_sec = WAIT_SEC


func _accept_inside_another_room() -> void:
	_push_pad(JOY_BUTTON_A)
	await _until(func() -> bool: return _names() == ["Você", "", "", ""])
	_friend.create_room()
	_steam.invite_accepted.emit(LOCALHOST)
	_equal([_names(), _status()], [[], "Procurando a sala..."], "an invite takes the host out of its own room")
	await _until(func() -> bool: return _names() == ["Aprendiz 1", "Você", "", ""])
	_equal(_names(), ["Aprendiz 1", "Você", "", ""], "and into the friend's")


func _accept_in_the_arena() -> void:
	_mine.leave_room()
	change_scene_to_file(ARENA_PATH)
	await _until(func() -> bool: return current_scene != null and current_scene.scene_file_path == ARENA_PATH)
	_steam.invite_accepted.emit(LOCALHOST)
	await _until(func() -> bool: return _names() == ["Aprendiz 1", "Você", "", ""])
	_equal(_names(), ["Aprendiz 1", "Você", "", ""], "the arena gives way to the friend's lobby")


func _accept_while_the_arena_opens() -> void:
	await _start_training()
	await process_frame
	_steam.invite_accepted.emit(LOCALHOST)
	_equal([_status(), _focused()], ["Procurando a sala...", "EnterButton"],
			"an invite brings the menu back from the way into the arena")
	await _until(func() -> bool:
		return current_scene != null and (current_scene.scene_file_path == ARENA_PATH
				or not (current_scene.get_node(^"Curtain/Shade") as Control).visible))
	await _until(func() -> bool: return _names() == ["Aprendiz 1", "Você", "", ""])
	_equal(_names(), ["Aprendiz 1", "Você", "", ""], "and the arena does not open over the lobby")


## Loading an arena leaves a moment with neither scene in the tree.
func _accept_while_an_arena_loads(start: Callable) -> void:
	await start.call()
	await _until(func() -> bool: return current_scene == null)
	var between_scenes: bool = current_scene == null
	_steam.invite_accepted.emit(LOCALHOST)
	await _until(func() -> bool: return _names() == ["Aprendiz 1", "Você", "", ""])
	_equal([between_scenes, _names()], [true, ["Aprendiz 1", "Você", "", ""]],
			"an arena that opens with the search under way gives way too: %s" % start.get_method())


## The match ends first, and that alone already sends the player to the menu. A
## menu opened twice leaves a node of the first one behind.
func _accept_during_a_match() -> void:
	await _start_match()
	await _until(func() -> bool: return _mine.playing)
	var leftovers: int = Node.get_orphan_node_ids().size()
	_steam.invite_accepted.emit(LOCALHOST)
	await _until(func() -> bool: return _names() == ["Aprendiz 1", "Você", "", ""])
	_equal([_names(), Node.get_orphan_node_ids().size() - leftovers],
			[["Aprendiz 1", "Você", "", ""], 0], "a match gives way too, and the menu opens once")


func _start_training() -> void:
	_mine.leave_room()
	await _until_menu()
	(current_scene.get_node(^"Screen/Menu/Column/TrainingButton") as Button).grab_focus()
	_push_pad(JOY_BUTTON_A)


## Straight to the start: that it needs a second player is menu_lobby_check's.
func _start_match() -> void:
	_mine.leave_room()
	await _until_menu()
	_push_pad(JOY_BUTTON_A)
	await _until(func() -> bool: return current_scene.has_node(^"Lobby"))
	(current_scene.get_node(^"Lobby") as Lobby).start_pressed.emit()


func _friends() -> Array[String]:
	var texts: Array[String] = []
	for button: Button in _friend_row().get_children():
		texts.append(button.text)
	return texts


func _friend_button(place: int) -> Button:
	return _friend_row().get_child(place) as Button


func _friend_row() -> Node:
	return current_scene.get_node(^"Lobby/Screen/Hud/Invites/Scroll/Margin/Friends")


func _caption() -> String:
	return (current_scene.get_node(^"Lobby/Screen/Hud/Invites/Caption") as Label).text


func _focused_text() -> String:
	return (root.gui_get_focus_owner() as Button).text


func _shown(path: String) -> bool:
	var base: Node = current_scene if path.begins_with("Screen/Menu") else current_scene.get_node(^"Lobby")
	return (base.get_node(path) as Control).visible
