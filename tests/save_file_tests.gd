class_name SaveFileTests
extends RefCounted
## The saves of the games from before the file got its present shape. Called by
## tests/run_tests.gd; save_check has what the group sees of its save.
## Intent: docs/CONTRACTS.md 8, a new version comes with the way from the last one, and
## docs/PROGRESS.md M3.11, "o que cada convidado veste".

## Written by the game when the file was of version 1.
const OLD: String = "res://tests/save_v1.json"
const NO_LOOKS: Dictionary = {
	"version": 2.0, "balance": 1234.0, "cycle": 2.0, "night": 2.0, "quota_target": 2100.0,
	"torn_pages": {"telekinetic_push": 2.0, "swap": 1.0}, "equipped_pages": ["swap"],
	"broom_id": "reinforced_broom", "cosmetics_unlocked": ["traffic_cone", "curled_moustache"],
	"cosmetics_equipped": {"hat": "traffic_cone"}, "cosmetics_of_guests": {},
}


static func run(equal: Callable) -> void:
	var folder: String = "user://save_file_tests_%d" % OS.get_process_id()
	var path: String = folder.path_join("save.json")
	var backup: String = path + SaveFile.BACKUP
	DirAccess.make_dir_absolute(folder)
	DirAccess.copy_absolute(OLD, path)
	var old: String = FileAccess.get_file_as_string(OLD)
	var progress: Dictionary = SaveFile.read(path)
	equal.call([progress, FileAccess.get_file_as_string(path)], [NO_LOOKS, old],
			"a save of version 1 opens whole, no guest wears anything yet, and reading changes no file")
	progress["cosmetics_of_guests"] = {"ana": {"hat": "top_hat"}}
	equal.call([SaveFile.write(path, progress), SaveFile.read(path), FileAccess.get_file_as_string(backup)],
			[true, progress, old], "the next write is of version 2, with the old file for its backup")
	FileAccess.open(path, FileAccess.WRITE).store_string(old.left(old.length() / 2))
	equal.call([SaveFile.read(path), SaveFile.read(backup)], [{}, NO_LOOKS],
			"half a save of version 1 does not open, and a whole backup of it does")
	for look: Variant in ["top_hat", {"hat": 7.0}]:
		progress["cosmetics_of_guests"] = {"ana": look}
		FileAccess.open(path, FileAccess.WRITE).store_string(JSON.stringify(progress))
		equal.call(SaveFile.read(path), {}, "nor does one with %s for what a guest wears" % [look])
	for file: String in [path, backup]:
		DirAccess.remove_absolute(file)
	DirAccess.remove_absolute(folder)
