class_name ChestBalloon
extends ItemUse
## The balloon that a chest hangs from on the way to the island (GDD 4.3): it is on while it
## holds the chest up, and pops when somebody takes the chest from it (SkyChests).
##
## Tree: Use (this, where the ropes meet the chest) > crossing_balloon_chest.glb, only its
##       Balloon

const POP_S: float = 0.12
const FILL_S: float = 0.6

var _change: Tween = null


func _ready() -> void:
	super()
	hide()


## No hand has a key for it: only a chest in nobody's hands hangs.
func press(is_down: bool) -> void:
	is_on = is_down and body.holder == 0


## It makes no noise and lasts until it pops.
func run(_delta: float) -> void:
	pass


func _switched() -> void:
	if _change != null:
		_change.kill()
	_change = create_tween()
	if is_on:
		show()
		scale = Vector3.ONE * 0.1
		_change.tween_property(self, ^"scale", Vector3.ONE, FILL_S).set_trans(
				Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		_audio.play_at(&"balloon_pop", global_position)
		_change.tween_property(self, ^"scale", Vector3.ONE * 1.35, POP_S).set_ease(Tween.EASE_OUT)
		_change.tween_callback(hide)
