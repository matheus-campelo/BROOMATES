class_name BroomSeatData
extends Resource
## Um assento da vassoura como DADO (Onda 3 arquitetura): papel, eixo de
## voo, verbo ativo e onde o mago senta. Os layouts de grupo 2/3/4 vivem
## no BroomData (.tres), nao em ifs espalhados: lugares = tamanho do
## grupo (GDD 3.2), upgrade muda performance/cesto, nunca quem joga.
## axis: yaw, altitude, throttle e &"none" (operador tatico sem eixo); dois eixos no
## mesmo assento se escrevem juntos com "_" (&"yaw_throttle"), or one of BroomPulls.WAYS
## for a seat that pulls the broom.
## verb: turbo, brake, winch, horn, shield e bait; dois verbos no mesmo
## assento se escrevem juntos com "_" (&"winch_bait", tabela do GDD 3.2).

@export var role: StringName = &"direction"
@export var axis: StringName = &"yaw"
@export var verb: StringName = &"turbo"
## Which seat of broom.tscn this is; the broom puts it at local_offset.
@export var marker_name: StringName = &"Seat1"
@export var local_offset: Vector3 = Vector3(0.0, 0.07, -0.55)


func _init(p_role: StringName = &"direction", p_axis: StringName = &"yaw",
		p_verb: StringName = &"turbo",
		p_marker_name: StringName = &"Seat1",
		p_local_offset: Vector3 = Vector3(0.0, 0.07, -0.55)) -> void:
	role = p_role
	axis = p_axis
	verb = p_verb
	marker_name = p_marker_name
	local_offset = p_local_offset


## Este assento comanda o eixo pedido (&"yaw"/&"altitude")?
func drives_axis(axis_name: StringName) -> bool:
	return axis == axis_name or String(axis_name) in String(axis).split("_")


## Any control that BroomCrew reads, an axis or a verb.
func commands(control: StringName) -> bool:
	return drives_axis(control) or has_verb(control)


func has_verb(verb_name: StringName) -> bool:
	return String(verb_name) in String(verb).split("_")
