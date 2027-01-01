class_name GuildContract
extends Node3D
## The Guild's contract: one sheet in the hands of each wizard, unrolled for as long as
## its player holds the key (CarryHands). It says which night of the cycle it is and how
## far the group is from the quota, as this computer heard it from the host. Its back has
## the stamps of the night just sold (GDD 3.6): the first time it goes up after a sale it
## shows them, and from then on it turns over each time.
##
## Tree: HandsController > GuildContract (prop_contract.glb, guild_contract.tscn)
##       |- TopRod (MeshInstance3D)
##       |- Sheet (MeshInstance3D, hangs from the rod) > Bar (MeshInstance3D), Title, Night,
##       |  Names, Coins, Sum, Seal (Label3D); Back (Node3D) > Title, Stamp1..3 (Node3D),
##       |  each with Plate (prop_contract_stamp.glb), Name, Who
##       '- BottomRod (MeshInstance3D)

const UNROLL_S: float = 0.28
const SHEET_M: float = 0.86
const BAR_M: float = 0.5
const SLAM_S: float = 0.13
const BETWEEN_STAMPS_S: float = 0.24
## In the order of NightStamps.Award.
const STAMP_NAMES: Array[String] = ["MÃO DE ALFACE", "CALVO DE GUERRA", "PASSAGEIRO CLANDESTINO"]
const STAMP_REASONS: Array[String] = ["%s: −%d em pancadas", "%s: chapéu ou barba ×%d",
		"%s: %d%% do voo só olhando"]

var _unrolling: Tween = null
var _shows_back: bool = false
## How many of the stamps on the back somebody earned.
var _stamped: int = 0

@onready var _game: GameManagerNode = get_node(^"/root/GameManager")
@onready var _economy: EconomyManagerNode = get_node(^"/root/EconomyManager")
@onready var _sheet: Node3D = $Sheet
@onready var _bottom_rod: MeshInstance3D = $BottomRod
@onready var _bar: MeshInstance3D = $Sheet/Bar
@onready var _night: Label3D = $Sheet/Night
@onready var _names: Label3D = $Sheet/Names
@onready var _coins: Label3D = $Sheet/Coins
@onready var _sum: Label3D = $Sheet/Sum
@onready var _seal: Label3D = $Sheet/Seal
@onready var _audio: AudioManagerNode = get_node(^"/root/AudioManager")
@onready var _stamps: Array[Node3D] = [$Sheet/Back/Stamp1, $Sheet/Back/Stamp2, $Sheet/Back/Stamp3]


func _ready() -> void:
	_economy.quota_updated.connect(_write.unbind(2))
	_game.phase_changed.connect(_write.unbind(1))
	_game.stamps_given.connect(_write_back)
	_write()
	_unroll(0.0)


func set_raised(is_raised: bool) -> void:
	if _unrolling != null:
		_unrolling.kill()
	visible = true
	_unrolling = create_tween()
	_unrolling.tween_method(_unroll, _sheet.scale.y, 1.0 if is_raised else 0.0,
			UNROLL_S).set_trans(Tween.TRANS_BACK if is_raised else Tween.TRANS_QUAD).set_ease(
			Tween.EASE_OUT)
	if not is_raised:
		_unrolling.tween_callback(hide)
		return
	_shows_back = not _game.stamps.is_empty() and not _shows_back
	_sheet.rotation.y = PI if _shows_back else 0.0
	if _shows_back:
		_slam_stamps()


## One by one, as the clerk would.
func _slam_stamps() -> void:
	for index: int in _stamps.size():
		var stamp: Node3D = _stamps[index]
		stamp.hide()
		if index < _stamped:
			_unrolling.tween_callback(stamp.show).set_delay(BETWEEN_STAMPS_S)
			# Hit the paper vertically: the longest name already spans its width.
			_unrolling.tween_property(stamp, ^"scale", Vector3(1.0, 0.78, 1.0), SLAM_S).from(
					Vector3(1.0, 1.5, 1.0)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			_unrolling.tween_callback(func() -> void:
				_audio.play_at(&"stamp", stamp.global_position))
			_unrolling.tween_property(stamp, ^"scale", Vector3.ONE, 0.1).set_trans(
					Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## How much of the sheet is out, from 0 to 1. A scale of zero has no inverse.
func _unroll(part: float) -> void:
	_sheet.scale.y = maxf(part, 0.02)
	_bottom_rod.position.y = -SHEET_M * _sheet.scale.y


func _write() -> void:
	var covered: int = _economy.quota_covered()
	var fee: int = _economy.inspection_fee()
	_night.text = tr("Noite %d de %d · Ciclo %d") % [_game.night,
			GameManagerNode.NIGHTS_PER_CYCLE, _game.cycle]
	_names.text = "Cota\nMoedas\nVistoria" if fee > 0 else "Cota\nMoedas"
	_coins.text = "%d\n%d" % [_economy.quota, _economy.balance]
	if fee > 0:
		_coins.text += "\n-%d" % fee
	_seal.visible = covered == _economy.quota
	_sum.text = "" if _seal.visible else tr("Faltam %d") % (_economy.quota - covered)
	var part: float = clampf(float(covered) / maxi(_economy.quota, 1), 0.001, 1.0)
	_bar.scale.x = part
	_bar.position.x = -BAR_M * 0.5 * (1.0 - part)


## Awards that nobody earned leave no gap, and a night without any gets a stamp too.
func _write_back() -> void:
	_shows_back = false
	_stamped = 0
	for award: int in STAMP_NAMES.size():
		var slot: int = _game.stamps[award * 2]
		if slot != GameManagerNode.NOBODY:
			_write_stamp(STAMP_NAMES[award], tr(STAMP_REASONS[award]) % [
					WizardPalette.player_name(slot), _game.stamps[award * 2 + 1]])
	if _stamped == 0:
		_write_stamp("NADA CONSTA", "noite exemplar, ou ninguém viu")


func _write_stamp(title: String, reason: String) -> void:
	(_stamps[_stamped].get_node(^"Name") as Label3D).text = title
	(_stamps[_stamped].get_node(^"Who") as Label3D).text = reason
	_stamped += 1
