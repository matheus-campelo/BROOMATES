extends Node3D
## Aplica o preset grafico do WorldEnvironment (M0.1).
##
## Padrao: preset medio (AgX + SSAO + fog volumetrica).
## Preset baixo: mesmo visual sem SSAO e sem fog volumetrica
## (meta 60 fps em PC medio, GDD §7).
##
## Uso: rodar com `-- --preset=low` ou trocar [member preset] no inspetor.
## O menu de configuracoes (M4.4) vai chamar [method apply_preset].

enum Preset { MEDIUM, LOW }

const ENV_MEDIUM: Environment = preload("res://assets/environments/base_world_env.tres")
const ENV_LOW: Environment = preload("res://assets/environments/base_world_env_low.tres")

@export var preset: Preset = Preset.MEDIUM:
	set(value):
		preset = value
		if is_node_ready():
			apply_preset(preset)

var _applying: bool = false

@onready var _world_environment: WorldEnvironment = $WorldEnvironment


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--preset=low":
			preset = Preset.LOW
		elif arg == "--preset=medium":
			preset = Preset.MEDIUM
	apply_preset(preset)


func apply_preset(value: Preset) -> void:
	if _applying:
		return
	_applying = true
	preset = value
	_world_environment.environment = ENV_LOW if preset == Preset.LOW else ENV_MEDIUM
	_applying = false
