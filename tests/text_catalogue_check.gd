extends SceneTree # seconds: 2 # green: TEXT CATALOGUE OK
## Intent (M4.9a): every text a player can read is in data/i18n/en.po, whose msgid is the
## Portuguese source, and a new hardcoded one is refused. Fails naming each text that is
## not there, has no English or does not keep the source's placeholders.

const CATALOGUE: String = "res://data/i18n/en.po"
const ROOTS: Array[String] = ["res://autoload", "res://data", "res://scenes"]
## The market's signs join the catalogue once the module slices that rewrite them merge.
const LATER: String = "res://scenes/world/modules/"
## String properties of a scene or resource that hold a name in the code, not words.
const NAMES: Array[String] = ["bone_name", "way", "marker_name", "resource_name"]
## A line with one of these writes to the log or names a node; "# untranslated: why" is
## for the rest that no player reads or that is the same in every language.
const NOT_SHOWN: String = "^\\s*(push_error|push_warning|printerr|print_rich|print|assert" \
		+ "|@export_group|@export_subgroup|@export_category)\\b" \
		+ "|get_node|find_child|has_node|\\.name = |# untranslated"

var _catalogue: Dictionary[String, String] = {}
var _missing: Array[String] = []
## The first branch swallows a &"name" or a ^"path" whole, so that its closing quote
## does not open the next literal.
var _literal: RegEx = RegEx.create_from_string(
		"[&^$]\"(?:[^\"\\\\\\n]|\\\\.)*\"|\"((?:[^\"\\\\\\n]|\\\\.)*)\"|#.*")
var _property: RegEx = RegEx.create_from_string(
		"(?m)^(?:metadata/)?(\\w+)(?:/\\w+)* = \"((?:[^\"\\\\]|\\\\.)*)\"")
var _not_shown: RegEx = RegEx.create_from_string(NOT_SHOWN)
var _placeholder: RegEx = RegEx.create_from_string("%[-+0-9.]*[sdf%]|\\{\\w+\\}")
## A phrase, an accented word, a Capitalized word or a SHOUTED one. A lone lowercase
## word reads as an identifier and gets past.
var _prose: RegEx = RegEx.create_from_string(
		"\\p{L}[^\\p{L}]* +[^\\p{L}]*\\p{L}|[À-ÿ]|^\\W*\\p{Lu}\\p{Ll}+\\W*$|^\\W*\\p{Lu}{3,}\\W*$")
var _letters: RegEx = RegEx.create_from_string("\\p{L}{2}")
var _assigns_text: RegEx = RegEx.create_from_string("(text|_text|caption)\\s*=[^=]")


func _init() -> void:
	_read_catalogue()
	for root_path: String in ROOTS:
		_walk(root_path)
	for line: String in _missing:
		printerr("FAIL: " + line)
	if _missing.is_empty():
		print("TEXT CATALOGUE OK (%d entries)" % _catalogue.size())
	else:
		printerr("FAIL: %d texts. Add each to data/i18n/en.po with its English and show it "
				% _missing.size() + "through tr() (docs/contracts/14-text.md).")
	quit(0 if _missing.is_empty() else 1)


func _read_catalogue() -> void:
	var translation: Translation = load(CATALOGUE) as Translation
	for source: StringName in translation.get_message_list():
		var english: String = translation.get_message(source)
		_catalogue[String(source)] = english
		if english.is_empty():
			_missing.append("en.po: no English for \"%s\"" % String(source).c_escape())
		elif _placeholders(source) != _placeholders(english):
			_missing.append("en.po: placeholders differ in \"%s\"" % String(source).c_escape())


func _placeholders(words: String) -> Array[String]:
	var found: Array[String] = []
	for hit: RegExMatch in _placeholder.search_all(words):
		found.append(hit.get_string())
	found.sort()
	return found


func _walk(folder: String) -> void:
	for sub: String in DirAccess.get_directories_at(folder):
		_walk(folder.path_join(sub))
	for file: String in DirAccess.get_files_at(folder):
		var path: String = folder.path_join(file)
		if path.begins_with(LATER) or file.ends_with("_check.gd"):
			continue
		if file.ends_with(".gd"):
			_read_script(path)
		elif file.ends_with(".tscn") or file.ends_with(".tres"):
			_read_resource(path)


func _read_script(path: String) -> void:
	var lines: PackedStringArray = FileAccess.get_file_as_string(path).split("\n")
	for number: int in lines.size():
		var line: String = lines[number]
		if _not_shown.search(line) != null:
			continue
		# A literal that runs over lines would get past everything below.
		if '"' in _literal.sub(line, "", true):
			_missing.append("%s:%d: write the text as a one-line literal" % [path, number + 1])
			continue
		var is_shown: bool = _assigns_text.search(line) != null
		for hit: RegExMatch in _literal.search_all(line):
			if hit.get_start(1) < 0:
				continue  # a comment
			var words: String = hit.get_string(1).c_unescape()
			var bare: String = _placeholder.sub(words, " ", true).strip_edges()
			if words.begins_with("res://") or words.begins_with("user://") \
					or words.begins_with("..") \
					or _letters.search(bare) == null:
				continue
			# A template with an action name is a key hint, however short its words.
			if is_shown or _prose.search(bare) != null or words.contains("[{"):
				_require(words, "%s:%d" % [path, number + 1])


func _read_resource(path: String) -> void:
	var body: String = FileAccess.get_file_as_string(path)
	for hit: RegExMatch in _property.search_all(body):
		var property: String = hit.get_string(1)
		var words: String = hit.get_string(2).c_unescape()
		# A recipe's display_name only labels it in the editor.
		if property in NAMES or (property == "display_name" and path.ends_with("sfx_bank.tres")):
			continue
		if _letters.search(words) != null:
			_require(words, "%s:%d" % [path, body.count("\n", 0, hit.get_start()) + 1])


func _require(words: String, where: String) -> void:
	if not _catalogue.has(words):
		_missing.append("%s: \"%s\" is not in the catalogue" % [where, words.c_escape()])
