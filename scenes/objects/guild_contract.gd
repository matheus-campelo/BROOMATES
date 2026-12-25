class_name GuildContract
extends Node3D
## Diegetic Guild contract raised over the wizard's shoulder while reading (no fullscreen
## menu, never pauses the game). Displays cycle/night, quota progress, inspection fee,
## balance and end-of-night bureaucratic stamps (M2.6).
##
## Tree: GuildContract (Node3D, no collision)
##       |- PaperMesh (MeshInstance3D)
##       |- FrontLabel (Label3D)
##       '- BackLabel (Label3D)

@onready var _front_label: Label3D = $FrontLabel
@onready var _back_label: Label3D = $BackLabel


func update_text(cycle: int, night: int, phase: StringName, balance: int,
		quota: int, paid: int, fee: int) -> void:
	if _front_label == null:
		return
	var phase_label: String = _phase_name(phase)
	_front_label.text = (
		"CONTRATO DA GUILDA\n"
		+ "Ciclo %d | Noite %d/3\n" % [cycle, night]
		+ "Fase: %s\n" % phase_label
		+ "Cota: %d / %d\n" % [paid, quota]
		+ "Vistoria: %d\n" % fee
		+ "Saldo: %d moedas" % balance
	)


func set_stamps(stamps: PackedStringArray) -> void:
	if _back_label == null:
		return
	if stamps.is_empty():
		_back_label.text = "CARIMBOS\n(nenhum ainda)"
		return
	_back_label.text = "CARIMBOS\n" + "\n".join(stamps)


func _phase_name(phase: StringName) -> String:
	match phase:
		GameManagerNode.PREPARATION:
			return "Preparacao"
		GameManagerNode.EXPEDITION:
			return "Expedicao"
		GameManagerNode.SETTLEMENT:
			return "Apuracao"
		_:
			return String(phase)
