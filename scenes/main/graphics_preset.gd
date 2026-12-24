extends Node3D
## Aplica o preset grafico completo (M0.1): Environment + sombra do sol
## + AA + escala de renderizacao do viewport.
##
## AA UNICO (Onda 3): SMAA, declarado no project.godot. MSAA fica
## DESLIGADO nos dois presets (custo de banda no Forward+ sem ganho
## sobre o SMAA na silhueta toy) - nada de AA duplicado.
## MEDIUM (padrao): AgX + SSAO + fog (normal e volumetrica) + glow,
## sombra direcional PSSM4 ate 60 m, SMAA, escala 1.0.
## LOW: mesmo ceu/tonemap, mas SSAO, fog (menos no frio), fog volumetrica e glow
## desligados no Environment, sombra do sol desligada, SMAA desligado
## e escala 0.75 (meta 60 fps em PC medio, GDD §7). Nada de custo alto
## fica ligado "por fora" do preset.
##
## Uso: rodar com `-- --preset=low` ou trocar [member preset] no inspetor.
## O menu de configuracoes (M4.4) vai chamar [method apply_preset].
##
## The mood (docs/ART_DIRECTION.md section 3) is chosen the same way, with
## `-- --mood=cold` or [member mood], and works in both presets. In the cold
## storage the sun is off: only lamps light it.

enum Preset { MEDIUM, LOW }
enum Mood { WARM, COLD }

const ENVIRONMENTS: Dictionary[Mood, Environment] = {
	Mood.WARM: preload("res://assets/environments/base_world_env.tres"),
	Mood.COLD: preload("res://assets/environments/cold_storage_env.tres"),
}

const MEDIUM_AA: Viewport.ScreenSpaceAA = Viewport.SCREEN_SPACE_AA_SMAA
const LOW_AA: Viewport.ScreenSpaceAA = Viewport.SCREEN_SPACE_AA_DISABLED
const MEDIUM_SCALE: float = 1.0
const LOW_SCALE: float = 0.75
const MEDIUM_SHADOW_MAX_DISTANCE: float = 60.0

@export var preset: Preset = Preset.MEDIUM:
	set(value):
		preset = value
		if is_node_ready():
			apply_preset(preset)
## For islands in the air: the menu's and the ones of a night.
@export var open_sky: bool = false
## How thick the air is under the open sky: it hides what is far away.
@export_range(0.0, 0.01) var haze: float = 0.004

@export var mood: Mood = Mood.WARM:
	set(value):
		mood = value
		if is_node_ready():
			apply_preset(preset)

var _applying: bool = false


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--preset=low":
			preset = Preset.LOW
		elif arg == "--preset=medium":
			preset = Preset.MEDIUM
		elif arg == "--mood=cold":
			mood = Mood.COLD
	apply_preset(preset)


func is_low() -> bool:
	return preset == Preset.LOW


func apply_preset(value: Preset) -> void:
	if _applying:
		return
	_applying = true
	preset = value
	var low: bool = preset == Preset.LOW

	var world_environment: WorldEnvironment = get_node_or_null(
		^"WorldEnvironment") as WorldEnvironment
	if world_environment != null:
		var environment: Environment = ENVIRONMENTS[mood]
		if open_sky:
			environment = _open_the_sky(environment)
		world_environment.environment = _low(environment) if low else environment

	var sun: DirectionalLight3D = get_node_or_null(^"Sun") as DirectionalLight3D
	if sun != null:
		# Sombra direcional e o custo fixo mais caro da arena greybox;
		# no LOW ela desliga inteira (sem PSSM "baratinho" escondido).
		sun.shadow_enabled = not low
		sun.visible = mood == Mood.WARM
		if not low:
			sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
			sun.directional_shadow_max_distance = MEDIUM_SHADOW_MAX_DISTANCE

	var viewport: Viewport = get_viewport()
	if viewport != null:
		viewport.msaa_3d = Viewport.MSAA_DISABLED  # AA unico: so SMAA
		viewport.screen_space_aa = LOW_AA if low else MEDIUM_AA
		viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		viewport.scaling_3d_scale = LOW_SCALE if low else MEDIUM_SCALE
	_applying = false


func _low(environment: Environment) -> Environment:
	var low: Environment = environment.duplicate() as Environment
	low.ssao_enabled = false
	low.volumetric_fog_enabled = false
	low.glow_enabled = false
	# The cold keeps its plain fog: without it, the low preset sees further.
	low.fog_enabled = mood == Mood.COLD
	return low


## The arena's environment hides the sky behind its fog, and that sky has a brown
## ground where here there is only more air.
func _open_the_sky(environment: Environment) -> Environment:
	var air: Environment = environment.duplicate_deep(
			Resource.DEEP_DUPLICATE_ALL) as Environment
	var sky: ProceduralSkyMaterial = air.sky.sky_material as ProceduralSkyMaterial
	sky.sky_top_color = Color(0.06, 0.42, 0.82)
	sky.sky_horizon_color = Color(1.0, 0.78, 0.45)
	sky.sky_curve = 0.12
	sky.ground_horizon_color = sky.sky_horizon_color
	sky.ground_bottom_color = Color(0.96, 0.60, 0.42)
	air.fog_density = haze
	air.fog_sky_affect = 0.0
	air.volumetric_fog_enabled = false
	air.adjustment_enabled = true
	air.adjustment_saturation = 1.22
	return air
