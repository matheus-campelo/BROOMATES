extends RefCounted
## Reads the scripts under scenes/, autoload/ and data/ and says who names whom.
## A reference is a class_name used as a word, or a res:// .gd path given to
## preload, load or extends. Comments and the text inside strings never count.

const ROOTS: PackedStringArray = ["res://scenes", "res://autoload", "res://data"]
const CLASS_LINE: String = "^class_name\\s+(\\w+)"
const WORD: String = "\\b[A-Z]\\w*\\b"
const PATH_REF: String = "(?:preload|load|extends)\\s*\\(?\\s*\"res://([^\"]+\\.gd)\""


static func read_graph() -> Dictionary[String, PackedStringArray]:
	var sources: Dictionary[String, String] = {}
	for root: String in ROOTS:
		for path: String in _gd_files(root):
			sources[path] = FileAccess.get_file_as_string(path)
	var owner_of: Dictionary[String, String] = _class_owners(sources)
	var graph: Dictionary[String, PackedStringArray] = {}
	for path: String in sources:
		graph[path] = _targets(path, sources[path], owner_of, sources)
	return graph


static func _gd_files(folder: String) -> PackedStringArray:
	var found: PackedStringArray = []
	var dir: DirAccess = DirAccess.open(folder)
	if dir == null:
		push_error("FAIL: cannot open %s" % folder)
		return found
	dir.list_dir_begin()
	var name: String = dir.get_next()
	while not name.is_empty():
		var child: String = folder + "/" + name
		if dir.current_is_dir():
			if not name.begins_with("."):
				found.append_array(_gd_files(child))
		elif name.ends_with(".gd"):
			found.append(child)
		name = dir.get_next()
	dir.list_dir_end()
	return found


static func _class_owners(sources: Dictionary[String, String]) -> Dictionary[String, String]:
	var owner_of: Dictionary[String, String] = {}
	var class_re: RegEx = RegEx.create_from_string(CLASS_LINE)
	for path: String in sources:
		for line: String in sources[path].split("\n"):
			var found: RegExMatch = class_re.search(line)
			if found != null:
				owner_of[found.get_string(1)] = path
	return owner_of


static func _targets(path: String, source: String, owner_of: Dictionary[String, String], sources: Dictionary[String, String]) -> PackedStringArray:
	var refs: Dictionary[String, bool] = {}
	var word_re: RegEx = RegEx.create_from_string(WORD)
	for found: RegExMatch in word_re.search_all(_code_only(source, false)):
		var word: String = found.get_string()
		if owner_of.has(word) and owner_of[word] != path:
			refs[owner_of[word]] = true
	var path_re: RegEx = RegEx.create_from_string(PATH_REF)
	for found: RegExMatch in path_re.search_all(_code_only(source, true)):
		var target: String = "res://" + found.get_string(1)
		if sources.has(target) and target != path:
			refs[target] = true
	var keys: Array[String] = []
	keys.assign(refs.keys())
	keys.sort()
	return PackedStringArray(keys)


## Returns the source without comments. Inside strings the text is kept only when
## keep_strings is true; the quotes stay either way, so a string still reads as one token.
static func _code_only(text: String, keep_strings: bool) -> String:
	var parts: PackedStringArray = []
	var quote: String = ""
	var escaped: bool = false
	var in_comment: bool = false
	for index: int in text.length():
		var ch: String = text[index]
		if in_comment:
			in_comment = ch != "\n"
			if ch == "\n":
				parts.append(ch)
		elif not quote.is_empty():
			var closes: bool = not escaped and ch == quote
			escaped = not escaped and ch == "\\"
			if keep_strings or closes:
				parts.append(ch)
			if closes:
				quote = ""
		elif ch == "#":
			in_comment = true
		else:
			if ch == "\"" or ch == "'":
				quote = ch
			parts.append(ch)
	return "".join(parts)
