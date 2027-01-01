class_name LostValue
extends VfxEffect
## The coins that a hit took from an item: a number that pops out of it, rises and fades
## (docs/ART_DIRECTION.md, visible physics).
##
## Tree: LostValue (Node3D) > Coins (Label3D)

const POP_S: float = 0.16
const RISE_M: float = 0.9
const LIFE_S: float = 1.3

@onready var _coins: Label3D = $Coins


func show_coins(coins: int) -> void:
	_coins.text = "−%d$" % coins
	_finish_after(LIFE_S)
	var tween: Tween = create_tween().set_parallel()
	_coins.scale = Vector3.ONE * 0.6
	tween.tween_property(_coins, ^"scale", Vector3.ONE, POP_S).set_trans(Tween.TRANS_BACK).set_ease(
			Tween.EASE_OUT)
	tween.tween_property(_coins, ^"position:y", _coins.position.y + RISE_M, LIFE_S).set_trans(
			Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(_coins, ^"modulate:a", 0.0, LIFE_S * 0.4).set_delay(LIFE_S * 0.6)
	tween.tween_property(_coins, ^"outline_modulate:a", 0.0, LIFE_S * 0.4).set_delay(LIFE_S * 0.6)
