extends Node3D
## Aplica o preset grafico completo (M0.1): Environment + sombra do sol
## + AA + escala de renderizacao do viewport.
##
## AA UNICO (Onda 3): SMAA, declarado no project.godot. MSAA fica
## DESLIGADO nos dois presets (custo de banda no Forward+ sem ganho
## sobre o SMAA na silhueta toy) - nada de AA duplicado.
## MEDIUM (padrao): AgX + SSAO + fog (normal e volumetrica) + glow,
## sombra direcional PSSM4 ate 60 m, SMAA, escala 1.0.
## LOW: mesmo ceu/tonemap, mas SSAO, fog, fog volumetrica e glow
## desligados no Environment, sombra do sol desligada, SMAA desligado
## e escala 0.75 (meta 60 fps em PC medio, GDD §7). Nada de custo alto
## fica ligado "por fora" do preset.
##
## Uso: rodar com `-- --preset=low` ou trocar [member preset] no inspetor.
## O menu de configuracoes (M4.4) vai chamar [method apply_preset].

enum Preset { MEDIUM, LOW }

const ENV_MEDIUM: Environment = preload("res://assets/environments/base_world_env.tres")
const ENV_LOW: Environment = preload("res://assets/environments/base_world_env_low.tres")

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

var _applying: bool = false


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--preset=low":
			preset = Preset.LOW
		elif arg == "--preset=medium":
			preset = Preset.MEDIUM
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
		world_environment.environment = ENV_LOW if low else ENV_MEDIUM

	var sun: DirectionalLight3D = get_node_or_null(^"Sun") as DirectionalLight3D
	if sun != null:
		# Sombra direcional e o custo fixo mais caro da arena greybox;
		# no LOW ela desliga inteira (sem PSSM "baratinho" escondido).
		sun.shadow_enabled = not low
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
