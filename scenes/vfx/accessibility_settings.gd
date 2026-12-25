class_name AccessibilitySettings
extends RefCounted
## Accessibility choices kept in user://settings.cfg (CONTRACTS 8), alongside
## [voice] and [volumes]. Shared by SubtitleHud (M2.13) and CameraJuice (M2.7d).

const SECTION: String = "accessibility"
const KEY_SHAKE: String = "camera_shake_enabled"
const KEY_SUBTITLES: String = "subtitles_enabled"

static var file_path: String = "user://settings.cfg"

var camera_shake_enabled: bool = true
var subtitles_enabled: bool = true


func _init() -> void:
	var file: ConfigFile = ConfigFile.new()
	if file.load(file_path) != OK:
		return
	camera_shake_enabled = file.get_value(SECTION, KEY_SHAKE, camera_shake_enabled) == true
	subtitles_enabled = file.get_value(SECTION, KEY_SUBTITLES, subtitles_enabled) == true


func save() -> void:
	var file: ConfigFile = ConfigFile.new()
	file.load(file_path)  # keeps [voice], [volumes] and any other section intact
	file.set_value(SECTION, KEY_SHAKE, camera_shake_enabled)
	file.set_value(SECTION, KEY_SUBTITLES, subtitles_enabled)
	file.save(file_path)


static func is_camera_shake_enabled() -> bool:
	return AccessibilitySettings.new().camera_shake_enabled


static func is_subtitles_enabled() -> bool:
	return AccessibilitySettings.new().subtitles_enabled


static func set_camera_shake_enabled(enabled: bool) -> void:
	var current: AccessibilitySettings = AccessibilitySettings.new()
	current.camera_shake_enabled = enabled
	current.save()


static func set_subtitles_enabled(enabled: bool) -> void:
	var current: AccessibilitySettings = AccessibilitySettings.new()
	current.subtitles_enabled = enabled
	current.save()
