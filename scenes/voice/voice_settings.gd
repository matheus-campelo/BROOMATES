class_name VoiceSettings
extends RefCounted
## The player's voice choices, kept in user://settings.cfg (CONTRACTS 8).

const SECTION: String = "voice"
## How loud each person is, by NetworkManager.person_of; whoever is as sent is not here.
const VOLUMES: String = "volumes"
## Godot's name for whatever device the system is using.
const ANY_DEVICE: String = "Default"

static var file_path: String = "user://settings.cfg"

var push_to_talk: bool = false
var input_device: String = ANY_DEVICE
var output_device: String = ANY_DEVICE


func _init() -> void:
	var file: ConfigFile = ConfigFile.new()
	if file.load(file_path) != OK:
		return
	push_to_talk = file.get_value(SECTION, "push_to_talk", push_to_talk) == true
	input_device = str(file.get_value(SECTION, "input_device", input_device))
	output_device = str(file.get_value(SECTION, "output_device", output_device))


func save() -> void:
	var file: ConfigFile = ConfigFile.new()
	file.load(file_path)  # other sections of the file stay as they are
	file.set_value(SECTION, "push_to_talk", push_to_talk)
	file.set_value(SECTION, "input_device", input_device)
	file.set_value(SECTION, "output_device", output_device)
	file.save(file_path)


static func volume_of(person: String) -> float:
	var file: ConfigFile = ConfigFile.new()
	file.load(file_path)
	var kept: Variant = file.get_value(VOLUMES, person, 1.0)
	return kept if kept is float else 1.0


static func keep_volume(person: String, volume: float) -> void:
	var file: ConfigFile = ConfigFile.new()
	file.load(file_path)
	file.set_value(VOLUMES, person, null if volume == 1.0 else volume)
	file.save(file_path)


## A saved device may be unplugged today; the choice is kept for when it returns.
static func plugged_in(device: String, devices: PackedStringArray) -> String:
	return device if devices.has(device) else ANY_DEVICE
