class_name WizardPosture
extends RefCounted
## Postura do mago: agachar/levantar com capsula, teto e escala do
## greybox (extraido de wizard_player.gd pelo teto de linhas). Quem chama
## e o dono do tick: o mago (P1 ou P2) via PlayerInput.crouch_held.
## Levantar exige o CeilingRay livre: teto baixo segura agachado mesmo
## soltando a tecla (sem isso o mago cliparia no lintel ao levantar).

const STAND_HEIGHT: float = 1.60
const CROUCH_HEIGHT: float = 1.05
const LERP_RATE: float = 14.0

var _collider: CollisionShape3D = null
var _ceiling_ray: RayCast3D = null
var _visual_root: WizardVisual = null
var _is_crouching: bool = false


## Refs da arvore do mago; a capsula ja vem duplicada por instancia
## (sub-recurso compartilhado vazaria o agachar p/ o outro jogador).
## A remote wizard has no ceiling ray: its owner already decided the posture.
func setup(collider: CollisionShape3D, ceiling_ray: RayCast3D,
		visual_root: WizardVisual) -> void:
	_collider = collider
	_ceiling_ray = ceiling_ray
	_visual_root = visual_root


func is_crouching() -> bool:
	return _is_crouching


## Avanca a postura um tick; retorna o estado real (teto pode segurar).
func update(delta: float, wants_crouch: bool) -> bool:
	if wants_crouch:
		_is_crouching = true
	elif _is_crouching and (_ceiling_ray == null or not _ceiling_ray.is_colliding()):
		_is_crouching = false
	var t: float = clampf(LERP_RATE * delta, 0.0, 1.0)
	var capsule: CapsuleShape3D = _collider.shape as CapsuleShape3D
	if capsule != null:
		capsule.height = lerpf(capsule.height,
			CROUCH_HEIGHT if _is_crouching else STAND_HEIGHT, t)
		_collider.position.y = capsule.height * 0.5
	if not _visual_root.has_model():
		_visual_root.scale.y = lerpf(_visual_root.scale.y,
			0.72 if _is_crouching else 1.0, t)
	return _is_crouching
