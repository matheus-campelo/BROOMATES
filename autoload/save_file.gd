class_name SaveFile
extends RefCounted
## One group's progress on disk, as JSON (CONTRACTS 8). Whatever happens in the middle
## of a write, the file or its backup is whole.
##
## Godot has no way to make the disk write at once, so a power cut can leave the newest
## file empty. The backup is there for that too.

const VERSION: int = 2
const BACKUP: String = ".bak"
const UNFINISHED: String = ".tmp"
## A file that this game could not read, put aside when it saves over it.
const UNREAD: String = ".unread"

## JSON has a single kind of number, which Godot reads as float.
const FIELDS: Dictionary[String, Variant.Type] = {
	"version": TYPE_FLOAT,
	"balance": TYPE_FLOAT,
	"cycle": TYPE_FLOAT,
	"night": TYPE_FLOAT,
	"quota_target": TYPE_FLOAT,
	"torn_pages": TYPE_DICTIONARY,
	"equipped_pages": TYPE_ARRAY,
	"broom_id": TYPE_STRING,
	"cosmetics_unlocked": TYPE_ARRAY,
	"cosmetics_equipped": TYPE_DICTIONARY,
	"cosmetics_of_guests": TYPE_DICTIONARY,
}


## Empty when there is no file, or when any part of it is not what it should be: the
## whole progress of the backup is worth more than half of this one.
static func read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json: JSON = JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return {}
	var progress: Dictionary = json.data
	_bring_up_to_date(progress)
	return progress if _is_sound(progress) else {}


## False when the disk refused, and then the file or its backup is as it was.
static func write(path: String, progress: Dictionary) -> bool:
	var file: FileAccess = FileAccess.open(path + UNFINISHED, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify({"version": VERSION}.merged(progress), "\t", false))
	file.close()
	# A full disk only shows here, and so would a progress that no game could open again.
	if read(path + UNFINISHED).is_empty():
		return false
	# On Windows, Godot deletes the file that a rename replaces before it renames, so the
	# old one moves out of the way first. Unread, it must not replace a good backup.
	if FileAccess.file_exists(path):
		var aside: String = UNREAD if read(path).is_empty() else BACKUP
		if DirAccess.rename_absolute(path, path + aside) != OK:
			return false
	return DirAccess.rename_absolute(path + UNFINISHED, path) == OK


## The file itself stays as it is until the next write. A file of a version that this game
## does not know stays unread.
static func _bring_up_to_date(progress: Dictionary) -> void:
	if is_same(progress.get("version"), 1.0):
		progress["cosmetics_of_guests"] = {}
		progress["version"] = 2.0


static func _is_sound(progress: Dictionary) -> bool:
	for field: String in FIELDS:
		if typeof(progress.get(field)) != FIELDS[field]:
			return false
	var pages: Dictionary = progress["torn_pages"]
	var looks: Array = progress["cosmetics_of_guests"].values() + [progress["cosmetics_equipped"]]
	if not looks.all(func(look: Variant) -> bool: return look is Dictionary):
		return false
	var names: Array = progress["equipped_pages"] + progress["cosmetics_unlocked"]
	for look: Dictionary in looks:
		names.append_array(look.values())
	return (progress["version"] == VERSION and progress["cycle"] >= 1 and progress["night"] >= 1
			and progress["night"] <= GameManagerNode.NIGHTS_PER_CYCLE
			and pages.values().all(func(charges: Variant) -> bool: return charges is float)
			and names.all(func(id: Variant) -> bool: return id is String))
