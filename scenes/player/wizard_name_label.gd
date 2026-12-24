class_name WizardNameLabel
extends Label3D
## The name over a wizard. Aboard it climbs one step per seat, or the names of a
## whole crew, seen from behind, would be written over each other.
##
## Tree: WizardPlayer or RemoteWizard > NameLabel (Label3D, wizard_name_label.tscn)

const STEP_M: float = 0.3
const CLIMB_S: float = 0.25

@onready var _on_foot_y: float = position.y


func _ready() -> void:
	var seat: SeatController = SeatController.of(get_parent())
	seat.boarded.connect(_climb_to)
	seat.seat_changed.connect(_climb_to)
	seat.disembarked.connect(_climb_to.bind(0))


func _climb_to(step: int) -> void:
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(
			self, ^"position:y", _on_foot_y + STEP_M * step, CLIMB_S)
