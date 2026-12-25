class_name LocalIdentity
extends RefCounted
## Who this player is on a local network, where no Steam account says it: a random
## key made once and kept in user://.
##
## Copies of the game open on one computer share that file and still are different
## players. Each takes the first free number by holding a port on this computer, which
## the system gives back even after a crash, so a copy opened again is who it was.

const FILE_PATH: String = "user://identity.key"
const KEY_BYTES: int = 32
const FIRST_PORT: int = 7790
const MAX_COPIES: int = 16

## What proves it to a host.
var credential: String

var _number: TCPServer = TCPServer.new()


func _init(path: String = FILE_PATH, first_port: int = FIRST_PORT) -> void:
	credential = ("%s %d" % [_key(path), _take_number(first_port)]).sha256_text()


static func _key(path: String) -> String:
	var kept: String = FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""
	if kept.length() == KEY_BYTES * 2:
		return kept
	var made: String = Crypto.new().generate_random_bytes(KEY_BYTES).hex_encode()
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(made)
	return made


func _take_number(first_port: int) -> int:
	for number: int in MAX_COPIES:
		if _number.listen(first_port + number, "127.0.0.1") == OK:
			return number
	return OS.get_process_id()
