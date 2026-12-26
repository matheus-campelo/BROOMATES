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
	var is_new: bool = not FileAccess.file_exists(path)
	var file: FileAccess = FileAccess.open(path,
			FileAccess.WRITE if is_new else FileAccess.READ_WRITE)
	if file == null:
		push_warning("%s could not be written." % path)
		return
	if is_new:
		file.store_csv_line(COLUMNS, SEPARATOR)
	file.seek_end()
	file.store_csv_line(PackedStringArray(Array(COLUMNS).map(
			func(column: String) -> String: return str(night[column]))), SEPARATOR)
