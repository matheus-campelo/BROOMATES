class_name StandingMirror
extends StaticBody3D
## The mirror beside the Guild (GDD 4.1), where players see from the front the wizard that
## they always follow from behind. A second camera looks out of the glass from where the
## eye would be on the other side of it.
##
## Tree: MirrorCorner > StandingMirror (StaticBody3D, standing_mirror.tscn)
##       |- the wooden frame and its feet (MeshInstance3D, joined by MeshMerge)
##       |- Shape (CollisionShape3D)
##       |- Glass (MeshInstance3D, mirror_glass.gdshader)
##       '- View (SubViewport) > Eye (Camera3D)

## Drawing the island twice costs, so only for who is close enough to see themselves.
const SHOW_M: float = 7.5
## Past this the reflection ends in the colour of the sky.
const DEEP_M: float = 45.0

@onready var _glass: MeshInstance3D = $Glass
@onready var _view: SubViewport = $View
@onready var _eye: Camera3D = $View/Eye
@onready var _size: Vector2 = (_glass.mesh as QuadMesh).size
@onready var _look: ShaderMaterial = _glass.material_override as ShaderMaterial


func _ready() -> void:
	MeshMerge.merge(self, [_glass])
	_look.set_shader_parameter(&"seen", _view.get_texture())


func _process(_delta: float) -> void:
	var viewer: Camera3D = get_viewport().get_camera_3d()
	if viewer == null:
		return
	var from: Vector3 = _glass.global_transform.affine_inverse() * viewer.global_position
	var is_seen: bool = from.z > 0.05 and from.length() < SHOW_M and _is_in_sight(viewer)
	_look.set_shader_parameter(&"is_on", is_seen)
	_view.render_target_update_mode = (SubViewport.UPDATE_ALWAYS if is_seen
			else SubViewport.UPDATE_DISABLED)
	if not is_seen:
		_eye.environment = null
		return
	if _eye.environment == null:
		_eye.environment = _plain(viewer.get_world_3d().environment)
	# The glass is the near end of what the eye sees, so nothing behind it gets in.
	_eye.global_transform = _glass.global_transform * Transform3D(
			Basis(Vector3.UP, PI), Vector3(from.x, from.y, -from.z))
	_eye.set_frustum(_size.y, Vector2(from.x, -from.y), from.z, from.z + DEEP_M)


func _is_in_sight(viewer: Camera3D) -> bool:
	return [Vector2.ZERO, Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(-0.5, 0.5),
			Vector2(0.5, 0.5)].any(func(corner: Vector2) -> bool:
		return viewer.is_position_in_frustum(_glass.global_transform * Vector3(
				corner.x * _size.x, corner.y * _size.y, 0.0)))


## The colours are toned once, with everything else on the screen, and not here too.
func _plain(environment: Environment) -> Environment:
	var plain: Environment = environment.duplicate() as Environment
	plain.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	plain.tonemap_exposure = 1.0
	plain.adjustment_enabled = false
	plain.ssao_enabled = false
	plain.glow_enabled = false
	plain.volumetric_fog_enabled = false
	return plain
