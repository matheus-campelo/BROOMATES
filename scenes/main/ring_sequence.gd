class_name RingSequence
extends Node3D
## Ordem e contador visual dos anéis de teste (anexado a `TestRings`).
##
## Árvore esperada:
##   GreyboxArena (GreyboxArena, emite `ring_passed`)
##   ├── TestRings (este script)
##   │   └── TestRing1..3 (Area3D) / MeshInstance3D, OrderLabel (Label3D "1".."3")
##   └── RingCounter (Label3D do ObjectiveDirector: relogio/pontos)
## Route (scenes/world/route.gd) hangs the rings of a crossing under another one: what lights
## up in them is Visual/Light, inside their model.
##
## Só guia o olhar, não bloqueia: quem conta a passagem continua sendo
## GreyboxArena (qualquer ordem registra). O próximo anel da sequência
## brilha forte, os futuros ficam apagados e os passados viram verdes,
## para a ordem 1→2→3 ser legível voando, sem placa nova.

const EMISSION_NEXT: float = 0.8
const EMISSION_PASSED: float = 0.5
const EMISSION_FUTURE: float = 0.12
const PASSED_COLOR: Color = Color(0.25, 0.75, 0.42)
const FUTURE_DIM: float = 0.6

var _passed: Dictionary = {}
var _backwards: bool = false
var _materials: Array[StandardMaterial3D] = []
var _base_colors: Array[Color] = []
var _labels: Array[Label3D] = []


func _ready() -> void:
	# Filhos de TestRings são só os anéis (contrato de GreyboxArena:
	# get_ring_count/índice vêm daqui) — labels vivem dentro de cada anel.
	for child: Node in get_children():
		var ring: Area3D = child as Area3D
		if ring == null:
			continue
		var mesh: MeshInstance3D = ring.get_node_or_null(
				^"Visual/Light" if ring.has_node(^"Visual/Light") else ^"MeshInstance3D") as MeshInstance3D
		var material: StandardMaterial3D = null
		if mesh != null and mesh.material_override is StandardMaterial3D:
			# Duplica p/ não mutar o sub-resource compartilhado da cena.
			material = (mesh.material_override as StandardMaterial3D).duplicate() as StandardMaterial3D
			mesh.material_override = material
		_materials.append(material)
		_base_colors.append(material.albedo_color if material != null else Color.WHITE)
		_labels.append(ring.get_node_or_null(^"OrderLabel") as Label3D)
	var arena: Node = get_parent()
	if arena != null and arena.has_signal(&"ring_passed"):
		arena.connect(&"ring_passed", _on_ring_passed)
	_refresh()


## Nova corrida do objetivo: aneis voltam ao estado inicial. Backwards, the last ring
## is the first to light.
func reset(backwards: bool = false) -> void:
	_backwards = backwards
	_passed.clear()
	_refresh()


func get_passed_count() -> int:
	return _passed.size()


func get_next_ring_index() -> int:
	var order: Array = range(_materials.size())
	if _backwards:
		order.reverse()
	for index: int in order:
		if not _passed.has(index):
			return index
	return -1


func _on_ring_passed(ring_index: int, _body: Node3D) -> void:
	if ring_index < 0 or ring_index >= _materials.size():
		return
	_passed[ring_index] = true
	_refresh()


func _refresh() -> void:
	var next: int = get_next_ring_index()
	for index: int in _materials.size():
		var material: StandardMaterial3D = _materials[index]
		var label: Label3D = _labels[index]
		if _passed.has(index):
			_apply_state(material, label, PASSED_COLOR, EMISSION_PASSED, 1.0)
		elif index == next:
			_apply_state(material, label, _base_colors[index], EMISSION_NEXT, 1.0)
		else:
			_apply_state(material, label, _base_colors[index], EMISSION_FUTURE, FUTURE_DIM)


func _apply_state(
		material: StandardMaterial3D, label: Label3D,
		color: Color, emission_energy: float, brightness: float) -> void:
	if material != null:
		material.albedo_color = Color(
			color.r * brightness, color.g * brightness, color.b * brightness)
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = emission_energy
	if label != null:
		# Numero sem dim: ordem legivel mesmo no anel futuro apagado;
		# quem apaga e o torus (albedo/emissao acima).
		label.modulate = color
