class_name VfxSwarm
extends MultiMeshInstance3D
## Many copies of one mesh that an effect places by itself, each with its own color.


func _init(shape: Mesh, count: int) -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = shape
	multimesh.instance_count = count
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	# What flies past the camera would fill the screen for a moment.
	material.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	material.distance_fade_min_distance = 1.0
	material.distance_fade_max_distance = 3.0
	material_override = material


## Unit spheres, for whoever places them to scale.
static func of_beads(count: int) -> VfxSwarm:
	var bead: SphereMesh = SphereMesh.new()
	bead.radius = 1.0
	bead.height = 2.0
	bead.radial_segments = 12
	bead.rings = 6
	return VfxSwarm.new(bead, count)


func place(index: int, where: Transform3D, color: Color) -> void:
	multimesh.set_instance_transform(index, where)
	multimesh.set_instance_color(index, color)
