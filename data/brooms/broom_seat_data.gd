class_name BroomSeatData
extends Resource
## Um assento da vassoura como DADO (Onda 3 arquitetura): papel, eixo de
## voo, verbo ativo e onde o mago senta. Os layouts de grupo 2/3/4 vivem
## no BroomData (.tres), nao em ifs espalhados: lugares = tamanho do
## grupo (GDD 3.2), upgrade muda performance/cesto, nunca quem joga.
## axis: &"yaw" | &"altitude" | &"none" (operador tatico sem eixo).
## verb: &"turbo" | &"winch_brake" | &"brake" | &"turbo_brake" |
## &"horn" | &"shield" | &"winch" (tabela de grupo do GDD 3.2).

@export var role: StringName = &"direction"
@export var axis: StringName = &"yaw"
@export var verb: StringName = &"turbo"
## Marker3D na cena da vassoura; ausente (Seat3/Seat4 no M0) e criado
## em runtime na local_offset pelo Broom.get_seat_marker().
@export var marker_name: StringName = &"Seat1"
@export var local_offset: Vector3 = Vector3(0.0, 0.45, -0.55)


func _init(p_role: StringName = &"direction", p_axis: StringName = &"yaw",
		p_verb: StringName = &"turbo",
		p_marker_name: StringName = &"Seat1",
		p_local_offset: Vector3 = Vector3(0.0, 0.45, -0.55)) -> void:
	role = p_role
	axis = p_axis
	verb = p_verb
	marker_name = p_marker_name
	local_offset = p_local_offset


## Este assento comanda o eixo pedido (&"yaw"/&"altitude")?
func drives_axis(axis_name: StringName) -> bool:
	return axis == axis_name


## Este assento tem o verbo pedido (turbo/freio incluem compostos)?
func has_verb(verb_name: StringName) -> bool:
	if verb == verb_name:
		return true
	if verb_name == &"turbo":
		return verb == &"turbo_brake"
	if verb_name == &"brake":
		return verb == &"winch_brake" or verb == &"turbo_brake"
	return false
