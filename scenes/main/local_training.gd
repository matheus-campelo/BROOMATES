class_name LocalTraining
extends StaticBody3D
## Toggle diegetico para treino 1P/2P local no mesmo PC dentro de online_world.tscn.
## Desativa-se por completo fora de NetworkManager.local_training (zero impacto online).
##
## Tree: OnlineWorld > LocalTraining (StaticBody3D)
##       |- CollisionShape3D, PostMesh
##       |- Board (Node3D) > FrameMesh, PanelMesh, TitleLabel, StatusLabel, HintLabel
##       '- Reach (Interactable) > Shape

signal partner_changed(active: bool)

const WIZARD_SCENE: PackedScene = preload("res://scenes/player/wizard_player.tscn")
const PROMPT_ON: String = "[{grab_interact}] Ativar 2P local"
const PROMPT_OFF: String = "[{grab_interact}] Voltar para 1P solo"
const STATUS_SOLO: String = "MODO: 1P SOLO\n[{broom_flight_mode}] troca o voo a bordo"
const STATUS_DUO: String = "MODO: 2P LOCAL ATIVO\nTroca de assento com 1 tecla"
const HINT_CONTROLS: String = "P2: [{p2_interact}] embarca\n[{p2_grab}] pega a caixa"

var _partner: WizardPlayer = null

@onready var _net: NetworkManagerNode = get_node(^"/root/NetworkManager")
@onready var _arena: GreyboxArena = $"../GreyboxArena"
@onready var _crew: WizardCrew = $"../WizardCrew"
@onready var _broom: Broom = $"../Broom"
@onready var _broom_sync: BroomSync = $"../BroomSync"
@onready var _crate_sync: CrateSync = $"../CrateSync"
@onready var _flight_sign: FlightSign = $"../FlightSign"
@onready var _audio: AudioDirector = $"../AudioDirector"
@onready var _vfx: VfxDirector = $"../VfxDirector"
@onready var _p1_camera: Camera3D = $"../WizardPlayer/CameraRig/SpringArm3D/Camera3D"
@onready var _status: Label3D = $Board/StatusLabel
@onready var _hint: Label3D = $Board/HintLabel
@onready var _reach: Interactable = $Reach


func _ready() -> void:
	if not _net.local_training:
		visible = false
		collision_layer = 0
		_reach.collision_layer = 0
		_reach.remove_from_group(Interactable.GROUP)
		set_physics_process(false)
		return
	_broom.allow_solo_flights = true
	if _flight_sign != null:
		_flight_sign.refresh()
	_reach.comes_first = true
	_reach.used.connect(_on_used)
	InputGlyphs.live.changed.connect(_refresh_sign)
	_refresh_sign()


func is_partner_active() -> bool:
	return is_instance_valid(_partner)


func get_partner() -> WizardPlayer:
	return _partner if is_instance_valid(_partner) else null


func toggle_partner() -> bool:
	if is_partner_active():
		disable_partner()
		return false
	enable_partner()
	return true


func enable_partner() -> WizardPlayer:
	if is_instance_valid(_partner):
		return _partner
	var p2: WizardPlayer = WIZARD_SCENE.instantiate() as WizardPlayer
	p2.name = &"WizardPlayerP2"
	p2.local_player_index = 1
	p2.owns_presentation = false
	p2.movement_reference_path = NodePath("../WizardPlayer")
	p2.color_variant = 1
	# Before it enters the tree: a camera that enters as current takes the view, and giving
	# it up later hands the view to whichever camera the engine finds, not back to P1's.
	(p2.get_node(^"CameraRig/SpringArm3D/Camera3D") as Camera3D).current = false
	get_parent().add_child(p2)
	p2.global_position = _arena.get_spawn_point(1)
	var name_label: Label3D = p2.get_node(^"NameLabel") as Label3D
	name_label.text = "Aprendiz 2"
	_crew.set_local_partner(p2)
	_audio.bind_wizard(p2)
	_audio.bind_hands(CarryHands.of(p2), p2)
	_audio.bind_seat(SeatController.of(p2), p2)
	_vfx.bind_wizard(p2)
	var p2_seat: SeatController = SeatController.of(p2)
	p2_seat.host_decides = true
	p2_seat.asked.connect(func(act: SeatController.Act) -> void:
		if is_instance_valid(p2):
			_broom_sync.act_for(p2, act, -_p1_camera.global_basis.z))
	var p2_hands: PlayerHands = CarryHands.of(p2) as PlayerHands
	p2_hands.host_decides = true
	p2_hands.asked.connect(func(act: PlayerHands.Act, body: RigidBody3D, charge: float) -> void:
		if is_instance_valid(p2):
			_crate_sync.hands_for(p2, act, _crate_sync.index_of(body), p2_hands.aim(), charge))
	_partner = p2
	_refresh_sign()
	partner_changed.emit(true)
	return p2


func disable_partner() -> void:
	if not is_instance_valid(_partner):
		_partner = null
		return
	var p2: WizardPlayer = _partner
	_partner = null
	if SeatController.of(p2).is_seated():
		_broom.release_seat(p2)
	CarryHands.of(p2).force_drop()
	_crew.set_local_partner(null)
	p2.queue_free()
	_refresh_sign()
	partner_changed.emit(false)


func _on_used(_wizard: WizardPlayer) -> void:
	toggle_partner()


func _refresh_sign() -> void:
	var active: bool = is_partner_active()
	_status.text = InputGlyphs.live.text(tr(STATUS_DUO if active else STATUS_SOLO))
	_hint.text = InputGlyphs.live.text(tr(HINT_CONTROLS))
	_reach.words = PROMPT_OFF if active else PROMPT_ON
