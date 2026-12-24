class_name VoiceSettings
extends RefCounted
## The player's voice choices, kept in user://settings.cfg (CONTRACTS 8).

const FILE_PATH: String = "user://settings.cfg"
const SECTION: String = "voice"
## Godot's name for whatever device the system is using.
const ANY_DEVICE: String = "Default"

var push_to_talk: bool = false
var input_device: String = ANY_DEVICE
var output_device: String = ANY_DEVICE

var _path: String


func _init(path: String = FILE_PATH) -> void:
	_path = path
	var file: ConfigFile = ConfigFile.new()
	if file.load(_path) != OK:
		return
	push_to_talk = file.get_value(SECTION, "push_to_talk", push_to_talk) == true
	input_device = str(file.get_value(SECTION, "input_device", input_device))
	output_device = str(file.get_value(SECTION, "output_device", output_device))


func save() -> void:
	var file: ConfigFile = ConfigFile.new()
	file.load(_path)  # other sections of the file stay as they are
	file.set_value(SECTION, "push_to_talk", push_to_talk)
	file.set_value(SECTION, "input_device", input_device)
	file.set_value(SECTION, "output_device", output_device)
	file.save(_path)


## A saved device may be unplugged today; the choice is kept for when it returns.
static func plugged_in(device: String, devices: PackedStringArray) -> String:
	return device if devices.has(device) else ANY_DEVICE
