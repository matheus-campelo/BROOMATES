extends Node3D
## Aplica o preset grafico completo (M0.1): Environment + sombra do sol
## + AA + escala de renderizacao do viewport + qualidade de sombra e SSAO.
##
## AA UNICO (Onda 3): SMAA, declarado no project.godot. MSAA fica
## DESLIGADO em todos os presets (custo de banda no Forward+ sem ganho
## sobre o SMAA na silhueta toy) - nada de AA duplicado.
## MEDIUM (padrao): AgX + SSAO + fog (normal e volumetrica) + glow,
## sombra direcional PSSM4 ate 60 m, SMAA, escala 1.0.
## LOW: mesmo ceu/tonemap, mas SSAO, fog (menos no frio), fog volumetrica e glow
## desligados no Environment, sombra do sol desligada, SMAA desligado
## e escala 0.75 (meta 60 fps em PC medio, GDD §7). Nada de custo alto
## fica ligado "por fora" do preset.
## HIGH: o MEDIUM com sombra do sol mais fina e macia e SSAO em resolucao
## cheia, para placas acima da GPU alvo. Nada que mude draw calls.
##
## Uso: rodar com `-- --preset=low` ou trocar [member preset] no inspetor.
## Command-line presets override the saved one for this launch.
##
## The mood (docs/ART_DIRECTION.md section 3) is chosen the same way, with
## `-- --mood=cold` or [member mood], and works in both presets. In the cold
## storage the sun is off: only lamps light it. In the supermarket the sun is stronger
## and the shadows darker, so the neons show. In a blackout the supermarket has no sun and
## hardly any sky (Blackout).

enum Preset { LOW, MEDIUM, HIGH }
const NAMES: Dictionary[String, String] = {"LOW": "Baixo", "MEDIUM": "Médio", "HIGH": "Alto"}

enum Mood { WARM, COLD, MARKET, BLACKOUT }

const ENVIRONMENTS: Dictionary[Mood, Environment] = {
	Mood.WARM: preload("res://assets/environments/base_world_env.tres"),
	Mood.COLD: preload("res://assets/environments/cold_storage_env.tres"),
	Mood.MARKET: preload("res://assets/environments/market_env.tres"),
	Mood.BLACKOUT: preload("res://assets/environments/blackout_env.tres"),
}
const MOOD_ARGS: Dictionary[String, Mood] = {
	"--mood=cold": Mood.COLD, "--mood=market": Mood.MARKET, "--mood=blackout": Mood.BLACKOUT}
const OPEN_SKY: ShaderMaterial = preload("res://assets/environments/open_sky.tres")

## All that tells the supermarket's environment, in a blackout or not, from the home island's.
const MARKET_CHANGES: Array[StringName] = [&"ambient_light_energy", &"glow_intensity",
	&"fog_light_color", &"adjustment_contrast", &"background_energy_multiplier",
	&"ambient_light_color", &"ambient_light_sky_contribution"]
## Of the home island's.
const SUNS: Dictionary[Mood, float] = {
	Mood.WARM: 1.0, Mood.COLD: 0.0, Mood.MARKET: 1.35, Mood.BLACKOUT: 0.0}
## How much of the light is left for eyes that just came into another one.
const DIMMEST: float = 0.2

const MEDIUM_AA: Viewport.ScreenSpaceAA = Viewport.SCREEN_SPACE_AA_SMAA
const LOW_AA: Viewport.ScreenSpaceAA = Viewport.SCREEN_SPACE_AA_DISABLED
const MEDIUM_SCALE: float = 1.0
const LOW_SCALE: float = 0.75
const SHADOW_MAX_DISTANCE: float = 60.0
const HIGH_SHADOW_ATLAS: int = 4096
const HIGH_SHADOW_FILTER: RenderingServer.ShadowQuality = RenderingServer.SHADOW_QUALITY_SOFT_HIGH
const HIGH_SSAO: RenderingServer.EnvironmentSSAOQuality = RenderingServer.ENV_SSAO_QUALITY_HIGH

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
## By mood, preset and sky. Kept, because a new sky takes some frames to give any light.
var _environments: Dictionary[Array, Environment] = {}
## The scene's own, in the light of the home island.
var _sun_energy: float = 1.0

@onready var _sun: DirectionalLight3D = get_node_or_null(^"Sun") as DirectionalLight3D


static func saved_key(file: ConfigFile, fallback: Preset = Preset.MEDIUM) -> String:
	var key: String = str(file.get_value("graphics", "preset", ""))
	return key if Preset.has(key) else Preset.find_key(fallback)


func _select(key: String) -> void:
	preset = Preset[key]


func _ready() -> void:
	if _sun != null:
		_sun_energy = _sun.light_energy
	_select(saved_key(SettingsFile.read(), preset))
	SettingsFile.live.preset_changed.connect(_select)
	for arg: String in OS.get_cmdline_user_args():
		var key: String = arg.trim_prefix("--preset=").to_upper()
		if arg.begins_with("--preset=") and Preset.has(key):
			_select(key)
		elif MOOD_ARGS.has(arg):
			mood = MOOD_ARGS[arg]
	apply_preset(preset)
	MeshMerge.merge(self, [], 0.0, MeshMerge.PROP_TRIANGLES)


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
		world_environment.environment = _environment_now()

	if _sun != null:
		# Sombra direcional e o custo fixo mais caro da arena greybox;
		# no LOW ela desliga inteira (sem PSSM "baratinho" escondido).
		_sun.shadow_enabled = not low
		_shine(SUNS[mood])
		if not low:
			_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
			_sun.directional_shadow_max_distance = SHADOW_MAX_DISTANCE

	var viewport: Viewport = get_viewport()
	if viewport != null:
		viewport.msaa_3d = Viewport.MSAA_DISABLED  # AA unico: so SMAA
		viewport.screen_space_aa = LOW_AA if low else MEDIUM_AA
		viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		viewport.scaling_3d_scale = LOW_SCALE if low else MEDIUM_SCALE
	_refine(preset == Preset.HIGH)
	_applying = false


## These are the renderer's own, not of a scene: whatever is not high goes back to the
## project's settings.
func _refine(high: bool) -> void:
	var shadows: String = "rendering/lights_and_shadows/directional_shadow/"
	var ssao: String = "rendering/environment/ssao/"
	RenderingServer.directional_shadow_atlas_set_size(HIGH_SHADOW_ATLAS if high
			else int(ProjectSettings.get_setting_with_override(shadows + "size")),
			bool(ProjectSettings.get_setting_with_override(shadows + "16_bits")))
	RenderingServer.directional_soft_shadow_filter_set_quality(HIGH_SHADOW_FILTER if high
			else int(ProjectSettings.get_setting_with_override(shadows + "soft_shadow_filter_quality")))
	RenderingServer.environment_set_ssao_quality(
			HIGH_SSAO if high else int(ProjectSettings.get_setting_with_override(ssao + "quality")),
			false if high else bool(ProjectSettings.get_setting_with_override(ssao + "half_size")),
			float(ProjectSettings.get_setting_with_override(ssao + "adaptive_target")),
			int(ProjectSettings.get_setting_with_override(ssao + "blur_passes")),
			float(ProjectSettings.get_setting_with_override(ssao + "fadeout_from")),
			float(ProjectSettings.get_setting_with_override(ssao + "fadeout_to")))


func _environment_now() -> Environment:
	var key: Array = [mood, preset, open_sky]
	if not _environments.has(key):
		var environment: Environment = ENVIRONMENTS[mood]
		if open_sky:
			environment = _open_the_sky(environment)
		_environments[key] = _low(environment) if is_low() else environment
	return _environments[key]


func _low(environment: Environment) -> Environment:
	var low: Environment = environment.duplicate() as Environment
	low.ssao_enabled = false
	low.volumetric_fog_enabled = false
	low.glow_enabled = false
	# The cold keeps its plain fog: without it, the low preset sees further.
	low.fog_enabled = mood == Mood.COLD
	return low


## The light between the home island (0) and the supermarket (1), which is in the mood
## market, for who is on the way. Only under the open sky, whose environment is this scene's
## own copy. The storm takes the supermarket that much of the way to a blackout, and so never
## makes it darker than a night that is already played in one.
func blend_market(amount: float, market: Mood = Mood.MARKET, storm: float = 0.0) -> void:
	var environment: Environment = ($WorldEnvironment as WorldEnvironment).environment
	for change: StringName in MARKET_CHANGES:
		environment.set(change, lerp(ENVIRONMENTS[Mood.WARM].get(change), lerp(
				ENVIRONMENTS[market].get(change), ENVIRONMENTS[Mood.BLACKOUT].get(change), storm), amount))
	_shine(lerpf(SUNS[Mood.WARM], lerpf(SUNS[market], SUNS[Mood.BLACKOUT], storm), amount))


## Out, and not only at 0, or its shadows would still be drawn.
func _shine(share: float) -> void:
	_sun.light_energy = _sun_energy * share
	_sun.visible = share > 0.0


## From 0, eyes used to the light, to 1. Only under the open sky, like blend_market.
func dim(amount: float) -> void:
	($WorldEnvironment as WorldEnvironment).environment.tonemap_exposure = lerpf(1.0, DIMMEST, amount)


## The arena's environment hides the sky behind its fog, and that sky has a brown
## ground where here there is only more air. No sky is seen from the cold storage.
func _open_the_sky(environment: Environment) -> Environment:
	var air: Environment = environment.duplicate_deep(
			Resource.DEEP_DUPLICATE_ALL) as Environment
	if mood == Mood.COLD:
		return air
	air.sky.sky_material = OPEN_SKY
	air.fog_density = haze
	air.fog_sky_affect = 0.0
	air.volumetric_fog_enabled = false
	air.adjustment_enabled = true
	air.adjustment_saturation = 1.22
	return air
