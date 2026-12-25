class_name GuildContract
extends Node3D
## The Guild's contract: one sheet in the hands of each wizard, unrolled for as long as
## its player holds the key (CarryHands). It says which night of the cycle it is and how
## far the group is from the quota, as this computer heard it from the host.
##
## Tree: HandsController > GuildContract (Node3D, guild_contract.tscn)
##       |- TopRod (MeshInstance3D)
##       |- Sheet (Node3D, hangs from the rod) > Paper, Rim, BarBack, Bar (MeshInstance3D),
##       |  Title, Night, Names, Coins, Sum (Label3D), Seal (Label3D)
##       '- BottomRod (MeshInstance3D)

const UNROLL_S: float = 0.28
const SHEET_M: float = 0.86
const BAR_M: float = 0.5

var _unrolling: Tween = null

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


func _ready() -> void:
	_economy.quota_updated.connect(_write.unbind(2))
	_game.phase_changed.connect(_write.unbind(1))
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


## How much of the sheet is out, from 0 to 1. A scale of zero has no inverse.
func _unroll(part: float) -> void:
	_sheet.scale.y = maxf(part, 0.02)
	_bottom_rod.position.y = -SHEET_M * _sheet.scale.y


func _write() -> void:
	var covered: int = _economy.quota_covered()
	var fee: int = _economy.inspection_fee()
	_night.text = "Noite %d de %d · Ciclo %d" % [_game.night,
			GameManagerNode.NIGHTS_PER_CYCLE, _game.cycle]
	_names.text = "Cota\nMoedas\nVistoria" if fee > 0 else "Cota\nMoedas"
	_coins.text = "%d\n%d" % [_economy.quota, _economy.balance]
	if fee > 0:
		_coins.text += "\n-%d" % fee
	_seal.visible = covered == _economy.quota
	_sum.text = "" if _seal.visible else "Faltam %d" % (_economy.quota - covered)
	var part: float = clampf(float(covered) / maxi(_economy.quota, 1), 0.001, 1.0)
	_bar.scale.x = part
	_bar.position.x = -BAR_M * 0.5 * (1.0 - part)
