class_name SettingsFile
extends RefCounted
## What each player chose on this computer, in user://settings.cfg (CONTRACTS 8). Whoever
## saves a section reads the file first, so that the others stay as they are.

static var path: String = "user://settings.cfg"


## Empty when there is no file, or none that can be read.
static func read() -> ConfigFile:
	var file: ConfigFile = ConfigFile.new()
	return file if file.load(path) == OK else ConfigFile.new()
