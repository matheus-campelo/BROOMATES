class_name FlightSign
extends StaticBody3D
## The board beside the broom's pad: the number of the flight that the broom takes now,
## one sentence for each seat in the color of its arrows, and how to change it. The
## flights have only numbers, so nobody playing knows which one is new.
##
## Tree: OnlineWorld > FlightSign (StaticBody3D)
##       |- CollisionShape3D, Post
##       '- Board (Node3D, which turns on the post) > Plate (SignBoard), Crest on its
##           back, TitleLabel, FrontLabel, BackLabel, HintLabel

const SENTENCES: Dictionary[BroomData.Flight, Array] = {
	BroomData.Flight.CLASSIC: ["Quem vai na frente vira,\nacelera e dá o turbo.", "Quem vai atrás\nsobe, desce e freia."],
	BroomData.Flight.DIAGONAL: ["Quem vai na frente sobe à\nesquerda e desce à direita.",
			"Quem vai atrás sobe à\ndireita e desce à esquerda."],
	BroomData.Flight.SPLIT: ["Quem vai na frente\nsobe e vira à esquerda.", "Quem vai atrás\ndesce e vira à direita."],
}
const HINT: String = "[{broom_flight_mode}] a bordo troca o voo"
const SOLO_SENTENCES: PackedStringArray = ["Treino livre: você vira,\nsobe, desce e dá o turbo.",
		"Expedição é de 2 a 4.\nChame alguém no orelhão."]
const CROWD_SENTENCE: String = "Os outros voos\nsão só para dupla."
const TURN_S: float = 0.55

var _shown: BroomData.Flight = BroomData.Flight.CLASSIC

@onready var _broom: Broom = $"../Broom"
@onready var _rings: RingSequence = $"../GreyboxArena/TestRings"
@onready var _audio: AudioManagerNode = get_node(^"/root/AudioManager")
@onready var _vfx: VfxDirector = $"../VfxDirector"
@onready var _board: Node3D = $Board
@onready var _title: Label3D = $Board/TitleLabel
@onready var _front: Label3D = $Board/FrontLabel
@onready var _back: Label3D = $Board/BackLabel
@onready var _hint: Label3D = $Board/HintLabel


func _ready() -> void:
	InputGlyphs.live.changed.connect(_write)
	_front.modulate = PullArrows.SEAT_COLORS[0]
	_back.modulate = PullArrows.SEAT_COLORS[1]
	_broom.crew_changed.connect(_follow_broom)
	_write()


func _follow_broom() -> void:
	_write()
	if _shown == _broom.flight:
		return
	_shown = _broom.flight
	_rings.reset()  # each flight flies the course from its first ring
	_audio.play_at(&"crane_lock", global_position, 1.0)
	_vfx.play_ring_glow_at(_board.global_position, 1.4)
	_board.rotation.y = -TAU
	create_tween().tween_property(_board, "rotation:y", 0.0, TURN_S).set_trans(
			Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func refresh() -> void:
	_write()


func _write() -> void:
	var is_pair: bool = _broom.group_size == 2
	var solo_flights: bool = _broom.allow_solo_flights and _broom.group_size == 1
	var can_switch: bool = is_pair or solo_flights
	var sentences: Array = ["", CROWD_SENTENCE]
	if is_pair or (solo_flights and _broom.flight != BroomData.Flight.CLASSIC):
		sentences = SENTENCES[_broom.flight]
	elif _broom.group_size == 1:
		sentences = SOLO_SENTENCES
	_title.text = tr("VOO %d") % (_broom.flight + 1)
	_front.text = sentences[0]
	_back.text = sentences[1]
	_hint.text = InputGlyphs.live.text(tr(HINT)) if can_switch else ""
