class_name WizardGreybox
extends RefCounted
## Greybox de EMERGENCIA do mago (M0.2), isolado do WizardVisual: so entra
## em cena quando o GLB falha (com push_error alto no WizardVisual), nunca
## como identidade alternativa silenciosa. Apagar quando o asset estiver
## garantido no repo (CONTRACTS secao 10: transicao, nao contrato).
## Retorna Dictionary: meshes/templates/sockets por slot, materiais de
## tintura da variante e o emblema de costas ja montado.


static func build(parent: Node3D, variant: int) -> Dictionary:
	var poncho: StandardMaterial3D = _matte(WizardPalette.variant_color(variant))
	var skin: StandardMaterial3D = _matte(Color(0.95, 0.82, 0.7))
	var dark: StandardMaterial3D = _matte(Color(0.11, 0.11, 0.13))
	var hat_mat: StandardMaterial3D = _matte(Color(0.22, 0.18, 0.35))
	var beard_mat: StandardMaterial3D = _matte(Color(0.94, 0.92, 0.88))
	_add_mesh(parent, _capsule(0.36, 1.08), poncho, Vector3(0.0, 0.56, 0.0))
	_add_mesh(parent, _sphere(0.27), skin, Vector3(0.0, 1.18, 0.0))
	for side: float in [-0.09, 0.09]:
		_add_mesh(parent, _sphere(0.036), dark, Vector3(side, 1.22, -0.24))
	var hat_socket: Marker3D = _socket(parent, "HatSocket", Vector3(0.0, 1.38, 0.0))
	var hat_visual: Node3D = Node3D.new()
	hat_visual.name = "HatVisual"
	hat_socket.add_child(hat_visual)
	_add_mesh(hat_visual, _cylinder(0.42, 0.44, 0.06), hat_mat, Vector3.ZERO)
	_add_mesh(hat_visual, _cylinder(0.03, 0.26, 0.62), hat_mat,
		Vector3(0.0, 0.32, 0.0))
	var beard_socket: Marker3D = _socket(parent, "BeardSocket",
		Vector3(0.0, 1.04, -0.24))
	var beard_visual: Node3D = Node3D.new()
	beard_visual.name = "BeardVisual"
	beard_socket.add_child(beard_visual)
	_add_mesh(beard_visual, _cylinder(0.2, 0.08, 0.38), beard_mat,
		Vector3(0.0, -0.14, 0.0))
	var emblem: Node3D = WizardPalette.build_back_emblem()
	emblem.position = Vector3(0.0, 0.62, 0.35)
	parent.add_child(emblem)
	WizardPalette.set_emblem_variant(emblem, variant)
	return {
		"meshes": {&"hat": hat_visual,
			&"beard": beard_visual},
		"templates": {&"hat": hat_visual,
			&"beard": beard_visual},
		"sockets": {&"hat": hat_socket,
			&"beard": beard_socket},
		"tint_materials": [poncho] as Array[StandardMaterial3D],
		"emblem": emblem,
	}


static func _socket(parent: Node3D, socket_name: String, pos: Vector3) -> Marker3D:
	var socket: Marker3D = Marker3D.new()
	socket.name = socket_name
	socket.position = pos
	parent.add_child(socket)
	return socket


static func _matte(color: Color) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.84
	return material


static func _capsule(radius: float, height: float) -> CapsuleMesh:
	var mesh: CapsuleMesh = CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	return mesh


static func _sphere(radius: float) -> SphereMesh:
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	return mesh


static func _cylinder(top_radius: float, bottom_radius: float,
		height: float) -> CylinderMesh:
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = top_radius
	mesh.bottom_radius = bottom_radius
	mesh.height = height
	return mesh


static func _add_mesh(parent: Node, mesh: Mesh, material: Material,
		pos: Vector3) -> void:
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = pos
	parent.add_child(instance)
