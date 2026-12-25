class_name VfxEffect
extends Node3D
## Base dos VFX procedurais (sem assets: malhas/materiais gerados em codigo).
##
## Arvore de cada efeito (montada em _ready pelo script filho):
##   <Efeito> (Node3D, script do efeito, ex.: vfx_dust_puff.tscn)
##   '- GPUParticles3D (um ou mais emissores, nomes estaveis)
## Contrato comum:
##   play(intensity)  -> dispara/reinicia o efeito (intensity 0..2)
##   stop()           -> para de emitir (particulas vivas terminam)
##   is_playing()     -> algum emissor emitindo ou animacao ativa
##   particle_budget()-> soma dos `amount` (orcamento, p/ teste/preset)
##   signal finished  -> efeito one-shot terminou (auto_free opcional)
## Tuning vem de VfxTuningData (data/vfx/vfx_tuning.tres por padrao).

signal finished(effect: VfxEffect)

const DEFAULT_TUNING: VfxTuningData = preload("res://data/vfx/vfx_tuning.tres")
const PUFF_CORE: float = 0.45

@export var tuning: VfxTuningData
## One-shot: libera o no sozinho ao terminar (uso via VfxDirector).
@export var auto_free: bool = false

var _emitters: Array[GPUParticles3D] = []
var _finished_emitted: bool = false


func _ready() -> void:
	if tuning == null:
		tuning = DEFAULT_TUNING
	_build()
	set_process(false)


## Sobrescrito por cada efeito: cria emissores/malhas a partir do tuning.
func _build() -> void:
	pass


## Dispara o efeito. Filhos sobrescrevem p/ comportamento proprio.
func play(intensity: float = 1.0) -> void:
	_finished_emitted = false
	for emitter: GPUParticles3D in _emitters:
		emitter.amount_ratio = clampf(intensity, 0.05, 1.0)
		emitter.restart()


func stop() -> void:
	for emitter: GPUParticles3D in _emitters:
		emitter.emitting = false


func is_playing() -> bool:
	for emitter: GPUParticles3D in _emitters:
		if emitter.emitting:
			return true
	return false


## Soma dos amounts: orcamento maximo de particulas vivas do efeito.
func particle_budget() -> int:
	var total: int = 0
	for emitter: GPUParticles3D in _emitters:
		total += emitter.amount
	return total


func emitter_count() -> int:
	return _emitters.size()


## Chamado pelo filho quando o one-shot acaba (timer/tween/particulas).
func _notify_finished() -> void:
	if _finished_emitted:
		return
	_finished_emitted = true
	finished.emit(self)
	if auto_free:
		queue_free()


## Agenda _notify_finished apos `seconds` (vida util do one-shot).
func _finish_after(seconds: float) -> void:
	_finished_emitted = false
	var timer: SceneTreeTimer = get_tree().create_timer(maxf(seconds, 0.01))
	timer.timeout.connect(_notify_finished)


# --- Fabricas procedurais compartilhadas -----------------------------------

## Emissor configurado e registrado (entra no orcamento e no play/stop).
func _make_emitter(emitter_name: StringName, amount: int,
		lifetime_sec: float, one_shot: bool) -> GPUParticles3D:
	var emitter: GPUParticles3D = GPUParticles3D.new()
	emitter.name = emitter_name
	emitter.amount = tuning.scaled_amount(amount)
	emitter.lifetime = maxf(lifetime_sec, 0.05)
	emitter.one_shot = one_shot
	emitter.explosiveness = 0.9 if one_shot else 0.0
	emitter.emitting = false
	# Caixa generosa: particulas nao somem ao sair do AABB padrao.
	emitter.visibility_aabb = AABB(Vector3(-6.0, -3.0, -6.0),
			Vector3(12.0, 8.0, 12.0))
	add_child(emitter)
	_emitters.append(emitter)
	return emitter


## Material de processo base: direcao, espalhamento, gravidade, cor com
## fade-out no fim da vida (rampa alfa) e escala com variacao.
func _make_process(direction: Vector3, spread_deg: float, speed: float,
		gravity: Vector3, color: Color, damping: float = 0.0
		) -> ParticleProcessMaterial:
	var process: ParticleProcessMaterial = ParticleProcessMaterial.new()
	process.direction = direction
	process.spread = spread_deg
	process.initial_velocity_min = speed * 0.55
	process.initial_velocity_max = speed
	process.gravity = gravity
	process.damping_min = damping
	process.damping_max = damping * 1.4
	process.scale_min = 0.7
	process.scale_max = 1.3
	var gradient: Gradient = Gradient.new()
	gradient.set_color(0, color)
	var faded: Color = color
	faded.a = 0.0
	gradient.set_color(1, faded)
	var ramp: GradientTexture1D = GradientTexture1D.new()
	ramp.gradient = gradient
	process.color_ramp = ramp
	return process


## Toy dust: puffs with a solid middle that swell and settle as they fade. An emitter
## compiles the shader of its process as soon as it gets it, so whatever else the
## process needs goes in before _make_dust.
func _make_dust_process(direction: Vector3, spread_deg: float, speed: float,
		color: Color = tuning.dust_color) -> ParticleProcessMaterial:
	var process: ParticleProcessMaterial = _make_process(direction, spread_deg,
			speed, Vector3(0.0, 0.5, 0.0), color, 2.4)
	_scale_over_life(process, 0.45, 1.0)
	return process


func _make_dust(emitter_name: StringName, amount: int, lifetime_sec: float,
		one_shot: bool, process: ParticleProcessMaterial, size: float,
		color: Color = tuning.dust_color) -> GPUParticles3D:
	var emitter: GPUParticles3D = _make_emitter(emitter_name, amount,
			lifetime_sec, one_shot)
	emitter.process_material = process
	var puff: QuadMesh = _soft_quad(size, color)
	(puff.material as StandardMaterial3D).albedo_texture = _radial_texture(PUFF_CORE)
	emitter.draw_pass_1 = puff
	# Born lower, the floor would cut every puff off with a hard edge.
	emitter.position.y = size * 0.3
	return emitter


func _scale_over_life(process: ParticleProcessMaterial, from: float, to: float) -> void:
	var curve: Curve = Curve.new()
	curve.add_point(Vector2(0.0, from))
	curve.add_point(Vector2(1.0, to))
	var texture: CurveTexture = CurveTexture.new()
	texture.curve = curve
	process.scale_curve = texture


## Quad billboard macio (textura radial procedural) p/ poeira/splash.
func _soft_quad(size: float, color: Color, energy: float = 0.0) -> QuadMesh:
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(size, size)
	quad.material = _billboard_material(color, energy, true)
	return quad


## Quad billboard alongado (faiscas do impacto fragil).
func _streak_quad(width: float, length: float, color: Color) -> QuadMesh:
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(width, length)
	quad.material = _billboard_material(color, 1.2, false)
	return quad


func _billboard_material(color: Color, energy: float,
		soft: bool) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.vertex_color_use_as_albedo = true
	material.albedo_color = Color(1.0, 1.0, 1.0, color.a)
	if soft:
		material.albedo_texture = _radial_texture()
	if energy > 0.0:
		material.emission_enabled = true
		material.emission = Color(color.r, color.g, color.b)
		material.emission_energy_multiplier = energy
	return material


## Material emissivo fosco p/ malhas solidas (estrela, lasca, anel).
func _solid_material(color: Color, energy: float) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.85
	if energy > 0.0:
		material.emission_enabled = true
		material.emission = Color(color.r, color.g, color.b)
		material.emission_energy_multiplier = energy
	return material


static var _radial_cache: Dictionary[float, GradientTexture2D] = {}


## White fading outwards from core, the share of the radius that stays solid.
static func _radial_texture(core: float = 0.0) -> GradientTexture2D:
	if _radial_cache.has(core):
		return _radial_cache[core]
	var gradient: Gradient = Gradient.new()
	gradient.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	gradient.set_offset(0, core)
	gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 64
	texture.height = 64
	_radial_cache[core] = texture
	return texture
