class_name CaptionList
extends VBoxContainer
## The sounds of the world that matter, in words, for whoever plays without sound. Each
## recipe of the sound bank says what its own are (CONTRACTS 5.2).

const TAG_SCENE: PackedScene = preload("res://scenes/voice/caption_tag.tscn")
const MOST: int = 4


func _ready() -> void:
	(get_node(^"/root/AudioManager") as AudioManagerNode).caption_heard.connect(_write)


## The newest at the bottom. The same words again are the same line, or four wizards
## thrown off the broom would fill the corner.
func _write(caption: String, at: Vector3) -> void:
	var ears: Camera3D = get_viewport().get_camera_3d()
	if ears == null or (at.is_finite()
			and ears.global_position.distance_to(at) > AudioManagerNode.REACH_M):
		return
	var tag: CaptionTag = null
	for line: CaptionTag in get_children():
		if line.get_caption() == caption:
			tag = line
	if tag == null:
		if get_child_count() == MOST:
			get_child(0).free()
		tag = TAG_SCENE.instantiate() as CaptionTag
		add_child(tag)
	move_child(tag, -1)
	tag.hear(caption, at)
