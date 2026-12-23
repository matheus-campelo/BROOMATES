class_name BroomDummy
extends Node
## Ocupante de teste da vassoura com PlayerInput de perfil: a vassoura
## le o snapshot seat_* dele, igual ao mago de verdade (sem corpo).


func _init(profile: int) -> void:
	var input: PlayerInput = PlayerInput.new()
	input.name = "PlayerInput"
	input.local_player_index = profile
	add_child(input)
