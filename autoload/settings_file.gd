class_name SettingsFile
extends RefCounted
## Settings are local to the screen, including in a room. Each write starts from disk
## because the voice panel can change its own sections between two slider movements.

signal preset_changed(key: String)
signal volume_changed(bus: StringName, percent: int)
signal camera_changed(sensitivity: float, shake: bool)
signal captions_changed(enabled: bool, pixels: int)

const BUSES: Dictionary[StringName, String] = {
	&"Master": "Geral", &"SFX": "Efeitos", &"Ambience": "Ambiente",
	&"Music": "Música", &"UI": "Interface", &"Voice": "Vozes",
}
const SIZES: Dictionary[int, String] = {24: "Normal", 32: "Grande", 40: "Maior"}
## By locale, each in its own name. The first is the source of every text.
const LANGUAGES: Dictionary[String, String] = {
	"pt_BR": "Português (Brasil)", # untranslated: a language names itself
	"en": "English", # untranslated: a language names itself
}
const MIN_SENSITIVITY: int = 25
const MAX_SENSITIVITY: int = 200

static var path: String = "user://settings.cfg"
static var live: SettingsFile = SettingsFile.new()


static func read() -> ConfigFile:
	var file: ConfigFile = ConfigFile.new()
	return file if file.load(path) == OK else ConfigFile.new()


static func language(file: ConfigFile) -> String:
	var value: Variant = file.get_value("interface", "language", "")
	return value if value is String and LANGUAGES.has(value) else LANGUAGES.keys()[0]


static func volume(file: ConfigFile, bus: StringName) -> int:
	return _percent(file, "audio", bus, 0, 100)


static func sensitivity(file: ConfigFile) -> int:
	return _percent(file, "camera", "sensitivity", MIN_SENSITIVITY, MAX_SENSITIVITY)


static func _percent(file: ConfigFile, section: String, key: String, low: int, high: int) -> int:
	var value: Variant = file.get_value(section, key, 100)
	return clampi(value, low, high) if value is int else 100


static func shake(file: ConfigFile) -> bool:
	return not is_same(file.get_value("accessibility", "camera_shake", true), false)


static func captions(file: ConfigFile) -> bool:
	return not is_same(file.get_value("accessibility", "captions", true), false)


static func caption_size(file: ConfigFile) -> int:
	var value: Variant = file.get_value("accessibility", "caption_size", 24)
	return value if value is int and SIZES.has(value) else 24


func keep(section: String, key: String, value: Variant) -> Error:
	var file: ConfigFile = read()
	file.set_value(section, key, value)
	var error: Error = file.save(path)
	if error != OK:
		return error
	match section:
		"interface":
			TranslationServer.set_locale(language(file))
		"audio":
			volume_changed.emit(key, volume(file, key))
		"graphics":
			preset_changed.emit(value)
		"camera", "accessibility":
			if key.begins_with("caption"):
				captions_changed.emit(captions(file), caption_size(file))
			else:
				camera_changed.emit(sensitivity(file) / 100.0, shake(file))
	return OK
