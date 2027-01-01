@abstract
class_name PictureShots
extends RefCounted
## The pictures of one subject. Extend this in a script, which may live outside the project, and
## give it to `tools/check.sh pictures`. Every script given is shot in the same game start, which
## is what costs: one script for each subject, one save() for each view and state of it.

## Frames drawn before a picture: what the last change started has to reach the screen.
const SETTLE_FRAMES: int = 9

var tree: SceneTree
var folder: String
var saved: int = 0


## Puts the subject in the tree, saves its pictures and takes the subject out again.
@abstract func take() -> void


## Saves what the window shows as <folder>/<picture>.png.
func save(picture: String, settle_frames: int = SETTLE_FRAMES) -> void:
	for frame: int in settle_frames:
		await RenderingServer.frame_post_draw
	var path: String = folder.path_join(picture + ".png")
	var problem: Error = tree.root.get_texture().get_image().save_png(path)
	if problem != OK:
		push_error("%s was not saved: %s" % [path, error_string(problem)])
		return
	saved += 1
	print("PICTURE ", path)
