extends RoomCheck # seconds: 8 # green: ^SAVE SUMMARY: [1-9][0-9]* passed, 0 failed
## A group's progress on this computer's disk, over games that open and close.
## Intent: docs/PROGRESS.md M2.2 "saldo, páginas guardadas, cosméticos e upgrades sobrevivem a
## fechar/abrir o jogo; save corrompido ou de versão antiga não trava o boot (fallback + backup)",
## M3.11 for what guests wear, docs/CONTRACTS.md 8 and docs/GDD.md 2.1 and 3.3 (a missed quota).
## Run: godot --headless --path . --script res://tests/save_check.gd

const PUSH: SpellData = preload("res://data/spells/telekinetic_push.tres")
const SWAP: SpellData = preload("res://data/spells/swap.tres")
const NEW_GROUP: Array = [0, 1, 1, 900, {}, [], &"apprentice_broom", [], {}, {}]
const GUESTS: Dictionary = {"ana": {&"hat": &"top_hat", &"beard": &"short_braid"}}

var _folder: String = "user://save_check_%d" % OS.get_process_id()
var _path: String = _folder.path_join("save.json")
var _recovered: Array[bool] = []


func _run() -> void:
	for test: Callable in [_progress_survives_closing, _a_debt_survives_closing,
			_a_missed_quota_takes_coins_and_broom, _a_night_is_saved_whole,
			_a_damaged_save_gives_way_to_the_backup, _a_write_cut_short_loses_nothing,
			_a_disk_that_refuses_is_tried_again, _a_guest_keeps_their_own_progress,
			_a_room_opens_with_what_the_file_says, _checks_leave_the_real_save_alone]:
		_clear_folder()
		DirAccess.make_dir_absolute(_folder)
		_recovered.clear()
		await test.call()
	_clear_folder()
	_finish("SAVE")


## The last change is in the very frame in which the game closes.
func _progress_survives_closing() -> void:
	var game: GameManagerNode = _open_game()
	_play_to_the_second_cycle(game)
	_close(game)
	game = _open_game()
	_equal(_progress(game), [1234, 2, 2, 2100, {&"telekinetic_push": 2, &"swap": 1},
			[&"swap"], &"reinforced_broom", [&"traffic_cone", &"curled_moustache"],
			{&"hat": &"traffic_cone"}, GUESTS], "everything is there when the game opens again")
	_equal([game.phase, _recovered], [&"preparation", []], "at home, before the night it was in")
	_close(game)


## CONTRACTS 4.4: a rescue without the coins is owed to the next sale.
func _a_debt_survives_closing() -> void:
	var game: GameManagerNode = _open_game()
	_economy_of(game).pay_rescue()
	_close(game)
	game = _open_game()
	_equal(_economy_of(game).balance, -60, "a group that owes a rescue still owes it")
	_economy_of(game).sell_book([PUSH, SWAP])
	_equal(_economy_of(game).balance, 80, "and the next sale pays it")
	_close(game)


func _a_missed_quota_takes_coins_and_broom() -> void:
	var game: GameManagerNode = _open_game()
	_play_to_the_second_cycle(game)
	game.start_night(2, 3)
	_end_night(game)
	_close(game)
	game = _open_game()
	_equal(_progress(game), [0, 1, 1, 900, {&"telekinetic_push": 2, &"swap": 1},
			[&"swap"], &"apprentice_broom", [&"traffic_cone", &"curled_moustache"],
			{&"hat": &"traffic_cone"}, GUESTS], "without the quota only the pages and the cosmetics stay")
	_close(game)


## Closing a cycle takes the coins first and opens the next one later: a file from in
## between would have neither the coins nor the cycle they paid for.
func _a_night_is_saved_whole() -> void:
	var game: GameManagerNode = _open_game()
	game.start_night(1, 3)
	_economy_of(game).balance = 1000
	await process_frame
	var written: Array[Array] = []
	var save: SaveManagerNode = game.get_node(^"../SaveManager")
	save.save_written.connect(func() -> void: written.append(_on_disk()))
	_end_night(game)
	_equal(_on_disk(), [1000.0, 1.0, 3.0], "the file waits for the whole step")
	await process_frame
	_equal(written, [[100.0, 2.0, 1.0]], "and has the coins and the cycle in one write")
	_close(game)


func _a_damaged_save_gives_way_to_the_backup() -> void:
	var game: GameManagerNode = _open_game()
	for coins: int in [300, 700]:
		_economy_of(game).balance = coins
		await process_frame
	_close(game)
	var whole: String = FileAccess.get_file_as_string(_path)
	var backup: String = FileAccess.get_file_as_string(_path + ".bak")
	var damages: Dictionary[String, PackedByteArray] = {
		"empty": PackedByteArray(),
		"cut in half": whole.left(whole.length() / 2).to_utf8_buffer(),
		"not text": Crypto.new().generate_random_bytes(400),
		"a list": "[1, 2]".to_utf8_buffer(),
		"without the night": whole.replace("\"night\"", "\"nigth\"").to_utf8_buffer(),
		"with a word for coins": whole.replace("700", "\"700\"").to_utf8_buffer(),
		"with a night that does not exist": whole.replace("\"night\": 1", "\"night\": 4").to_utf8_buffer(),
		"with a page without charges": whole.replace("pages\": {}", "pages\": {\"swap\": null}").to_utf8_buffer(),
		"of an older version": whole.replace("\"version\": 2", "\"version\": 0").to_utf8_buffer(),
		"of a newer version": whole.replace("\"version\": 2", "\"version\": 3").to_utf8_buffer(),
	}
	for damage: String in damages:
		_put(_path, damages[damage])
		_put(_path + ".bak", backup.to_utf8_buffer())
		game = _open_game()
		await process_frame
		_equal([_economy_of(game).balance, _recovered, FileAccess.get_file_as_bytes(_path) == damages[damage]],
				[300, [true], true], "a save %s: the backup opens, and opening changes no file" % damage)
		_recovered.clear()
		_economy_of(game).balance = 350
		_close(game)
		_equal([_on_disk()[0], FileAccess.get_file_as_string(_path + ".bak") == backup,
				FileAccess.get_file_as_bytes(_path + ".unread") == damages[damage]], [350.0, true, true],
				"and playing on keeps the backup and the file that nobody could read")
	for file: String in [_path, _path + ".bak"]:
		_put(file, "{".to_utf8_buffer())
	game = _open_game()
	_equal([_progress(game), _recovered], [NEW_GROUP, [false]], "without a backup either, a new group starts")
	_close(game)


## What a crash leaves at each step of a write: the new file unfinished, then the old one
## already moved to the backup.
func _a_write_cut_short_loses_nothing() -> void:
	var game: GameManagerNode = _open_game()
	_economy_of(game).balance = 500
	_close(game)
	_put(_path + ".tmp", "{\"version\": 2, \"bal".to_utf8_buffer())
	game = _open_game()
	_equal([_economy_of(game).balance, _recovered], [500, []], "an unfinished file does not count")
	_economy_of(game).balance = 600
	_close(game)
	DirAccess.rename_absolute(_path, _path + ".bak")
	game = _open_game()
	_equal([_economy_of(game).balance, _recovered], [600, [true]], "and between the two renames there is the backup")
	_close(game)


func _a_disk_that_refuses_is_tried_again() -> void:
	DirAccess.remove_absolute(_folder)
	var game: GameManagerNode = _open_game()
	_economy_of(game).balance = 500
	await process_frame
	_equal([_economy_of(game).balance, FileAccess.file_exists(_path)], [500, false], "the game goes on without its folder")
	DirAccess.make_dir_absolute(_folder)
	await _until(func() -> bool: return FileAccess.file_exists(_path))
	_equal(_on_disk(), [500.0, 1.0, 1.0], "and saves once the disk lets it")
	_close(game)


## CONTRACTS 8: the coins that a guest sees are the host's, and must not end up in their file.
func _a_guest_keeps_their_own_progress() -> void:
	var guest_path: String = _folder.path_join("guest.json")
	var host: GameManagerNode = _open_game()
	var guest: GameManagerNode = _open_game(guest_path)
	_economy_of(guest).balance = 40
	await process_frame
	var file: String = FileAccess.get_file_as_string(guest_path)
	await _gather([_net_of(host), _net_of(guest)])
	for game: GameManagerNode in [host, guest]:
		_economy_of(game).balance = 777
	await process_frame
	_equal([_on_disk()[0], FileAccess.get_file_as_string(guest_path) == file], [777.0, true],
			"in a room the host's file changes and the guest's does not")
	_net_of(guest).leave_room()
	_equal(_economy_of(guest).balance, 40, "out of the room the guest has their own coins again")
	_close(host)
	_net_of(guest).create_room()
	_close(guest)
	_equal(FileAccess.get_file_as_string(guest_path), file, "and their file is as it was")


## Two copies of the game can be open on one computer (LocalIdentity).
func _a_room_opens_with_what_the_file_says() -> void:
	var idle: GameManagerNode = _open_game()
	var other: GameManagerNode = _open_game()
	_economy_of(other).balance = 900
	_close(other)
	_net_of(idle).create_room()
	_equal(_economy_of(idle).balance, 900, "a copy that was open all along hosts with what the other one saved")
	_net_of(idle).leave_room()
	_put(_path, "{".to_utf8_buffer())
	_net_of(idle).create_room()
	_equal([_economy_of(idle).balance, _recovered], [900, []], "and keeps it if the file goes bad while it is open")
	_close(idle)


## The checks run on the computers of people who play.
func _checks_leave_the_real_save_alone() -> void:
	var before: String = FileAccess.get_md5("user://save.json")
	(root.get_node(^"EconomyManager") as EconomyManagerNode).balance += 1
	await process_frame
	_equal(FileAccess.get_md5("user://save.json"), before, "a check that moves the game's own coins saves nothing")


func _open_game(path: String = _path) -> GameManagerNode:
	var net: NetworkManagerNode = _logged_game(path)
	var game: GameManagerNode = _add_night(net)
	var save: SaveManagerNode = SaveManagerNode.new()
	save.name = &"SaveManager"
	save.path = path
	save.save_recovered.connect(_recovered.append)
	net.get_parent().add_child(save)
	return game


func _close(game: GameManagerNode) -> void:
	_close_games([_net_of(game)])


func _play_to_the_second_cycle(game: GameManagerNode) -> void:
	var economy: EconomyManagerNode = _economy_of(game)
	for page: SpellData in [PUSH, PUSH, SWAP]:
		economy.sell_book([page], 0)
	economy.equip_page(SWAP.id)
	economy.broom_id = &"reinforced_broom"
	economy.unlock_cosmetic(&"traffic_cone")
	economy.unlock_cosmetic(&"curled_moustache")
	economy.equip_cosmetic(&"hat", &"traffic_cone")
	economy.keep_look("ana", GUESTS["ana"])
	game.start_night(2, 1)
	economy.set_quota_for(4)
	_end_night(game)
	economy.balance = 1234


static func _progress(game: GameManagerNode) -> Array:
	var economy: EconomyManagerNode = _economy_of(game)
	return [economy.balance, game.cycle, game.night, economy.quota, economy.pages, economy.equipped,
			economy.broom_id, economy.cosmetics_unlocked, economy.cosmetics_equipped, economy.looks_of_guests]


func _on_disk() -> Array:
	var file: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_path))
	return [file["balance"], file["cycle"], file["night"]]


static func _put(path: String, bytes: PackedByteArray) -> void:
	FileAccess.open(path, FileAccess.WRITE).store_buffer(bytes)


func _clear_folder() -> void:
	for file: String in DirAccess.get_files_at(_folder):
		DirAccess.remove_absolute(_folder.path_join(file))
	DirAccess.remove_absolute(_folder)
