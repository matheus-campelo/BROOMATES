extends SceneTree
## Takes the pictures of every PictureShots script given, in one game start.
## Usage: tools/check.sh pictures <folder> <shots.gd>...


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	var failed: bool = false
	for path: String in arguments.slice(1):
		var script: GDScript = load(path) as GDScript
		var shots: PictureShots = (script.new() as PictureShots) if script != null else null
		if shots == null:
			push_error("%s is not a PictureShots" % path)
			failed = true
			continue
		shots.tree = self
		shots.folder = arguments[0]
		await shots.take()
		if shots.saved == 0:
			push_error("%s saved no picture" % path)
			failed = true
	quit(1 if failed else 0)
