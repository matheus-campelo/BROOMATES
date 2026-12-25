class_name SignalProbe
extends WinchProbe
## WinchProbe for the checks of what players tell each other without a voice: also tells
## the bubbles and the captions that each game has on the screen, whose hat is up in a
## greeting, and where its camera is.

## The numbers of ArenaSignals.choices.
const UP: int = 0
const WATCH_OUT: int = 1
const DOWN: int = 4
## The hat of a wizard that only moves stays closer to the head than this.
const HAT_UP_M: float = 0.2

var _captions: CaptionList = null
## The skeletons watched so far, and the slot of each one whose hat is up.
var _watched: Array[Skeleton3D] = []
var _hats_up: Array[int] = []


func signals() -> ArenaSignals:
	return get_tree().current_scene.get_node(^"ArenaSignals") as ArenaSignals


func wheel() -> SignalWheel:
	return signals().get_node(^"Screen/Wheel") as SignalWheel


func _observe() -> Dictionary:
	var report: Dictionary = super()
	if _captions == null:
		_captions = get_tree().current_scene.find_children("*", "CaptionList", true, false)[0]
	for body: Node in get_tree().get_nodes_in_group(&"players"):
		_watch_hat(body)
	var said: Array[String] = []
	var places: Array[Vector3] = []
	for bubble: SignalBubble in signals().get_node(^"Marks/Bubbles").get_children():
		if bubble.visible:
			said.append(_words_of(bubble))
			places.append(bubble.get_place())
	var turns: Dictionary[String, float] = {}
	for line: CaptionTag in _captions.get_children():
		turns[line.get_caption()] = (line.get_node(^"Row/Way") as WayMark).get_turn()
	_hats_up.sort()
	report.merge({
		"signals": said,
		"signal_places": places,
		"wheel": wheel().is_open(),
		"captions": turns,
		"hats_up": _hats_up,
		"camera": get_viewport().get_camera_3d().global_transform,
	})
	return report


## As the player reads it: a friend's bubble starts with the name.
func _words_of(bubble: SignalBubble) -> String:
	var speaker: Label = bubble.get_node(^"Plate/Row/Words/Speaker") as Label
	var title: String = (bubble.get_node(^"Plate/Row/Words/Title") as Label).text
	return "%s: %s" % [speaker.text, title] if speaker.visible else title


## The pose with everything on top of it only exists while the skeleton says so.
func _watch_hat(body: Node) -> void:
	var skeleton: Skeleton3D = (body.get_node(^"VisualRoot") as WizardVisual).get_skeleton()
	if skeleton in _watched:
		return
	_watched.append(skeleton)
	var hat: int = skeleton.find_bone(&"HatBone")
	var slot: int = _slot_shown(body)
	skeleton.skeleton_updated.connect(func() -> void:
		_hats_up.erase(slot)
		if skeleton.get_bone_pose_position(hat).y > skeleton.get_bone_rest(hat).origin.y + HAT_UP_M:
			_hats_up.append(slot))


## Every game has that on the screen, said by that player.
func all_read(slot: int, title: String) -> bool:
	return players().all(func(viewer: int) -> bool:
		return (title if viewer == slot else "Aprendiz %d: %s" % [slot + 1, title]) in shown_by(viewer, "signals"))


@rpc("authority", "call_local", "reliable")
func tilt(stick: Vector2) -> void:
	RoomCheck.tilt_pad(JOY_AXIS_RIGHT_X, stick.x)
	RoomCheck.tilt_pad(JOY_AXIS_RIGHT_Y, stick.y)


## Everything a changed game could send to say what it may not, or for somebody else.
## Only the first of the last two may come through: they are sent at once.
@rpc("authority", "call_remote", "reliable")
func cheat_at_signals(victim: int) -> void:
	var host: int = NetworkManagerNode.HOST_ID
	for index: int in [-1, 99]:
		signals().request_signal.rpc_id(host, index, Vector3.ZERO)
	for nowhere: Vector3 in [Vector3(NAN, 0.0, 0.0), Vector3(0.0, 0.0, 9000.0)]:
		signals().request_signal.rpc_id(host, WATCH_OUT, nowhere)
	for target: int in [host, victim]:
		signals().share_signal.rpc_id(target, 0, DOWN, Vector3.ZERO)
	for index: int in [UP, DOWN]:
		signals().request_signal.rpc_id(host, index, Vector3.ZERO)
