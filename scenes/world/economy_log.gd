class_name EconomyLog
extends RefCounted
## What each sold night of a host gave, one line each, to set the quotas by (GDD 6.2). It
## stays on this computer, nothing reads or sends it, and it names no player (CONTRACTS 8.1).

const FILE_PATH: String = "user://economy_log.csv"
const COLUMNS: PackedStringArray = ["day_utc", "version", "room", "players", "cycle", "night",
		"route", "daily", "copies", "torn", "book_coins", "loot_coins", "income", "balance", "fee",
		"quota", "outcome", "balloon_chests"]
## The one that a spreadsheet in Portuguese splits columns at.
const SEPARATOR: String = ";"

## The checks choose another file.
static var path: String = FILE_PATH


## The night goes on whether or not the disk takes the line.
static func add(night: Dictionary[String, Variant]) -> void:
	# As in SaveManager: a check must not write among the nights that somebody played.
	if path == FILE_PATH and Engine.get_main_loop().get_script() != null:
		return
	var file: FileAccess = FileAccess.open(path,
			FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	if file == null or not _takes(file, night):
		push_warning("%s could not be written." % path)


static func _takes(file: FileAccess, night: Dictionary[String, Variant]) -> bool:
	var start: int = file.get_length()
	file.seek_end()
	var is_stored: bool = start > 0 or file.store_csv_line(COLUMNS, SEPARATOR)
	is_stored = is_stored and file.store_csv_line(PackedStringArray(Array(COLUMNS).map(
			func(column: String) -> String: return str(night[column]))), SEPARATOR)
	# Godot answers true for what still waits in memory too. A full disk only shows in how long
	# the file is once it had to be written.
	var end: int = file.get_position()
	file.flush()
	if is_stored and file.get_length() == end:
		return true
	# Half a line would run into the next night's.
	file.resize(start)
	return false
