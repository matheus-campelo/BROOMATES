class_name TumbleStars
extends VfxEffect
## Estrelas girando sobre a cabeca durante o tombo (leitura comica classica).
##
## Arvore: TumbleStars (Node3D, filho do mago)
##         '- Star0..StarN (MeshInstance3D, estrela procedural emissiva)
## Sem particulas: N malhas orbitando em _process (barato e deterministico).
## API: play(duration_sec) gira por `duration` (use a do tumble_started);
##      stop() encerra ja. Origem = a cabeca de `wearer`, onde o tombo a
##      deixar; sem ele, onde o no estiver.

## A fall lays the body down, so the head is nowhere near where it stood.
var wearer: WizardVisual = null

var _stars: Array[MeshInstance3D] = []
var _time_left: float = 0.0
var _angle: float = 0.0


func _build() -> void:
	var star_mesh: ArrayMesh = _make_star_mesh(tuning.star_size)
	var material: StandardMaterial3D = _solid_material(
			tuning.star_color, tuning.star_energy)
	for index: int in tuning.star_count:
		var star: MeshInstance3D = MeshInstance3D.new()
		star.name = "Star%d" % index
		star.mesh = star_mesh
		star.material_override = material
		star.visible = false
		add_child(star)
		_stars.append(star)


## intensity aqui e a duracao do tombo em segundos (1.2-2.0 no GDD);
## valores <= 0.1 usam 1.6s. Estrelas somem no fim (signal finished).
func play(intensity: float = 1.6) -> void:
	_time_left = intensity if intensity > 0.1 else 1.6
	_angle = 0.0
	for star: MeshInstance3D in _stars:
		star.visible = true
	set_process(true)
	_update_orbit(0.0)


func stop() -> void:
	_time_left = 0.0
	for star: MeshInstance3D in _stars:
		star.visible = false
	set_process(false)


func is_playing() -> bool:
	return _time_left > 0.0


func star_count() -> int:
	return _stars.size()


func _process(delta: float) -> void:
	if _time_left <= 0.0:
		return
	_time_left -= delta
	if _time_left <= 0.0:
		stop()
		_notify_finished()
		return
	_update_orbit(delta)


func _update_orbit(delta: float) -> void:
	_angle += tuning.star_orbit_speed_rad * delta
	if wearer != null:
		global_position = wearer.get_cosmetic_spawn_position(WizardVisual.SLOT_HAT)
	var camera: Camera3D = get_viewport().get_camera_3d()
	var facing: Basis = camera.global_basis if camera != null else Basis.IDENTITY
	for index: int in _stars.size():
		var phase: float = _angle + TAU * float(index) / float(_stars.size())
		var bob: float = sin(phase * 2.0) * 0.05
		_stars[index].position = Vector3(
				cos(phase) * tuning.star_orbit_radius,
				tuning.star_height + bob,
				sin(phase) * tuning.star_orbit_radius)
		# Seen from the side a star is only a bar, so each one rocks towards the camera.
		_stars[index].global_basis = facing * Basis(Vector3.BACK, phase * 0.7) \
				* Basis(Vector3.UP, sin(phase) * 0.6)


## Estrela de 5 pontas extrudada (prisma), gerada por triangulacao em leque.
static func _make_star_mesh(size: float) -> ArrayMesh:
	var points: Array[Vector2] = []
	for index: int in 10:
		var radius: float = size if index % 2 == 0 else size * 0.45
		var angle: float = PI * 0.5 + float(index) * PI / 5.0
		points.append(Vector2(cos(angle), sin(angle)) * radius)
	var depth: float = size * 0.35
	var vertices: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	for index: int in 10:
		var a: Vector2 = points[index]
		var b: Vector2 = points[(index + 1) % 10]
		# Tampa frontal e traseira (leque a partir do centro).
		_push_triangle(vertices, normals, Vector3(0.0, 0.0, depth),
				Vector3(a.x, a.y, depth), Vector3(b.x, b.y, depth))
		_push_triangle(vertices, normals, Vector3(0.0, 0.0, -depth),
				Vector3(b.x, b.y, -depth), Vector3(a.x, a.y, -depth))
		# Lateral.
		_push_triangle(vertices, normals, Vector3(a.x, a.y, depth),
				Vector3(a.x, a.y, -depth), Vector3(b.x, b.y, -depth))
		_push_triangle(vertices, normals, Vector3(a.x, a.y, depth),
				Vector3(b.x, b.y, -depth), Vector3(b.x, b.y, depth))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _push_triangle(vertices: PackedVector3Array,
		normals: PackedVector3Array, a: Vector3, b: Vector3,
		c: Vector3) -> void:
	var normal: Vector3 = (b - a).cross(c - a).normalized()
	vertices.append_array(PackedVector3Array([a, b, c]))
	normals.append_array(PackedVector3Array([normal, normal, normal]))
