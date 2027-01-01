class_name SaveManagerNode
extends Node
## Keeps the group's progress from one time the game is opened to the next (CONTRACTS
## 5.4 and 8). It lives on the computer of whoever hosts: playing in somebody else's
## room never changes the file of a guest.
##
## Tree: SaveManager (Node, autoload)
##       '- RetryTimer (Timer, one shot)

signal save_loaded(version: int)
signal save_written
## The file could not be read. Without a backup either, the group starts over.
signal save_recovered(from_backup: bool)

const FILE_PATH: String = "user://save.json"
## An antivirus can hold a file for a moment right after it is written.
const RETRY_SEC: float = 2.0

## Whoever sets it before _ready chooses another file.
var path: String = FILE_PATH

## What a group that never played has.
var _new_group: Dictionary = {}
## The progress as the file has it.
var _kept: Dictionary = {}
## False while the progress in this game is not for the file: in somebody else's room it
## may be the host's.
var _is_ours: bool = true
var _retry_timer: Timer = Timer.new()

@onready var _net: NetworkManagerNode = get_node(^"../NetworkManager")
@onready var _economy: EconomyManagerNode = get_node(^"../EconomyManager")
@onready var _game: GameManagerNode = get_node(^"../GameManager")


func _ready() -> void:
	_retry_timer.name = &"RetryTimer"
	_retry_timer.one_shot = true
	_retry_timer.wait_time = RETRY_SEC
	_retry_timer.timeout.connect(_save)
	add_child(_retry_timer)
	# The checks run the game under a SceneTree script of their own, on the computer of
	# somebody who may also play: they must not reach that person's progress.
	if path == FILE_PATH and get_tree().get_script() != null:
		_is_ours = false
		return
	_new_group = _snapshot()
	_open()
	# At the end of the frame, because closing a cycle takes the coins before it opens the
	# next one, and a file from in between would cost the group both.
	_economy.progress_changed.connect(_save, CONNECT_DEFERRED)
	_game.night_started.connect(_save.unbind(2), CONNECT_DEFERRED)
	_net.connection_state_changed.connect(_on_state_changed)


func _exit_tree() -> void:
	_save()


func _on_state_changed(state: StringName) -> void:
	if state == NetworkManagerNode.CONNECTED:
		_is_ours = false
	elif not _is_ours:
		_is_ours = true
		_open()
	elif state == NetworkManagerNode.HOSTING and _save() and not SaveFile.read(path).is_empty():
		# Another copy of the game on this computer may have played since. A file that went
		# bad in the meantime is worth less than what this game remembers.
		_open()


func _open() -> void:
	var progress: Dictionary = SaveFile.read(path)
	if progress.is_empty() and (FileAccess.file_exists(path)
			or FileAccess.file_exists(path + SaveFile.BACKUP)):
		progress = SaveFile.read(path + SaveFile.BACKUP)
		push_warning("%s could not be read. %s" % [path, "A new group starts."
				if progress.is_empty() else "The backup was opened."]) # untranslated: log
		save_recovered.emit(not progress.is_empty())
	_resume(_new_group if progress.is_empty() else progress)
	_kept = _snapshot()
	if not progress.is_empty():
		save_loaded.emit(SaveFile.VERSION)


## True when nothing is left to write.
func _save() -> bool:
	var progress: Dictionary = _snapshot()
	if not _is_ours or progress == _kept:
		return true
	if not SaveFile.write(path, progress):
		push_error("%s could not be written." % path)
		if _retry_timer.is_inside_tree():
			_retry_timer.start()
		return false
	_kept = progress
	save_written.emit()
	return true


func _snapshot() -> Dictionary:
	return {
		"balance": _economy.balance,
		"cycle": _game.cycle,
		"night": _game.night,
		"quota_target": _economy.quota,
		"torn_pages": _economy.pages.duplicate(),
		"equipped_pages": _economy.equipped.duplicate(),
		"broom_id": _economy.broom_id,
		"cosmetics_unlocked": _economy.cosmetics_unlocked.duplicate(),
		"cosmetics_equipped": _economy.cosmetics_equipped.duplicate(),
		"cosmetics_of_guests": _economy.looks_of_guests.duplicate(true),
	}


func _resume(progress: Dictionary) -> void:
	_economy.balance = progress["balance"]
	_economy.quota = progress["quota_target"]
	_economy.pages.assign(progress["torn_pages"])
	_economy.equipped.assign(progress["equipped_pages"])
	_economy.broom_id = progress["broom_id"]
	_economy.cosmetics_unlocked.assign(progress["cosmetics_unlocked"])
	_economy.cosmetics_equipped.assign(progress["cosmetics_equipped"])
	_economy.looks_of_guests.clear()
	for person: String in progress["cosmetics_of_guests"]:
		var look: Dictionary[StringName, StringName] = {}
		look.assign(progress["cosmetics_of_guests"][person])
		_economy.looks_of_guests[person] = look
	_game.start_night(progress["cycle"], progress["night"])
