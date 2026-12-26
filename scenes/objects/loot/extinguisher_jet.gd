class_name ExtinguisherJet
extends ItemUse
## The arcane extinguisher blows whoever holds it towards where they look (GDD 3.5), and
## every second of it takes 15 % of what it is worth. Each computer pushes its own wizard:
## how others move comes from theirs.
##
## Tree: Use (this, at the nozzle) > Foam (FoamJet)

## m/s2. Just short of what lifts a wizard who looks as far up as the camera goes, so it
## makes a jump long but never takes the broom's place.
const THRUST: float = 20.0
const COST_PER_S: float = 0.15

var _spent: float = 0.0

@onready var _foam: FoamJet = $Foam


func run(delta: float) -> void:
	super(delta)
	if not is_on:
		return
	_spent += COST_PER_S * delta
	if _spent >= ItemWorth.PERCENT:
		_spent -= ItemWorth.PERCENT
		ItemWorth.set_integrity(body, ItemWorth.integrity_of(body) - ItemWorth.PERCENT)


func _physics_process(_delta: float) -> void:
	var hands: PlayerHands = CarryHands.on(body) as PlayerHands if is_on else null
	if hands != null:
		(hands.get_parent() as WizardPlayer).air.push += hands.aim() * THRUST


func _switched() -> void:
	super()
	_foam.set_blowing(is_on)
