class_name WizardAnimationsExtra
extends RefCounted
## Poses extras do mago, separadas de `WizardAnimations` p/ respeitar o
## teto de 250 linhas por script: pouso (`land`/`land_hard`), sentado na
## vassoura (`sit_idle`) e agachado parado (`crouch_idle`).
## Mesmo formato de pose: Dictionary osso -> Vector3 em GRAUS nos eixos
## do mundo (frente -Z); X positivo balanca membro p/ frente, tronco
## p/ frente = X negativo. `hips_pos` = deslocamento (m) do `hips`;
## osso omitido numa pose = rest. Chaves: Array de [tempo, pose].

## Absorcao de pouso: contato -> squash (joelho/tronco) -> rebound leve
## -> neutro. `depth` escala a profundidade (1.0 normal, ~1.45 duro) e
## `t_scale` estica os tempos (0.28 s normal, ~0.38 s duro). Os bracos
## compensam p/ frente/baixo no squash; chapeu/barba atrasam (lag).
static func land_keys(depth: float, t_scale: float) -> Array:
	var d: float = depth
	return [
		[0.0, {"hips_pos": Vector3(0.0, -0.015 * d, 0.0),
			"thigh_r": Vector3(20.0, 0.0, 4.0), "thigh_l": Vector3(12.0, 0.0, -4.0),
			"shin_r": Vector3(-30.0, 0.0, 0.0), "shin_l": Vector3(-22.0, 0.0, 0.0),
			"foot_r": Vector3(10.0, 0.0, 0.0), "foot_l": Vector3(10.0, 0.0, 0.0),
			"chest": Vector3(-6.0 * d, 0.0, 0.0), "HeadBone": Vector3(8.0, 0.0, 0.0),
			"upper_arm_r": Vector3(-18.0, 0.0, 30.0),
			"upper_arm_l": Vector3(-18.0, 0.0, -30.0),
			"forearm_r": Vector3(16.0, 0.0, 0.0), "forearm_l": Vector3(16.0, 0.0, 0.0)}],
		[0.11 * t_scale, {"hips_pos": Vector3(0.0, -0.085 * d, 0.015),
			"thigh_r": Vector3(44.0 * d, 0.0, 5.0), "thigh_l": Vector3(38.0 * d, 0.0, -5.0),
			"shin_r": Vector3(-60.0 * d, 0.0, 0.0), "shin_l": Vector3(-54.0 * d, 0.0, 0.0),
			"foot_r": Vector3(16.0, 0.0, 0.0), "foot_l": Vector3(16.0, 0.0, 0.0),
			"spine": Vector3(-10.0 * d, 0.0, 0.0), "chest": Vector3(-16.0 * d, 0.0, 0.0),
			"HeadBone": Vector3(12.0, 0.0, 0.0), "HatBone": Vector3(10.0, 0.0, 0.0),
			"BeardBone": Vector3(-8.0, 0.0, 0.0),
			"upper_arm_r": Vector3(34.0 * d, 0.0, 14.0),
			"upper_arm_l": Vector3(34.0 * d, 0.0, -14.0),
			"forearm_r": Vector3(20.0, 0.0, 0.0), "forearm_l": Vector3(20.0, 0.0, 0.0)}],
		[0.19 * t_scale, {"hips_pos": Vector3(0.0, 0.012, 0.0),
			"thigh_r": Vector3(14.0, 0.0, 3.0), "thigh_l": Vector3(10.0, 0.0, -3.0),
			"shin_r": Vector3(-20.0, 0.0, 0.0), "shin_l": Vector3(-16.0, 0.0, 0.0),
			"chest": Vector3(-3.0, 0.0, 0.0), "HeadBone": Vector3(3.0, 0.0, 0.0),
			"HatBone": Vector3(-4.0, 0.0, 0.0), "BeardBone": Vector3(4.0, 0.0, 0.0),
			"upper_arm_r": Vector3(6.0, 0.0, 8.0), "upper_arm_l": Vector3(6.0, 0.0, -8.0),
			"forearm_r": Vector3(12.0, 0.0, 0.0), "forearm_l": Vector3(12.0, 0.0, 0.0)}],
		[0.28 * t_scale, {"hips_pos": Vector3(0.0, -0.004, 0.0),
			"thigh_r": Vector3(6.0, 0.0, 2.0), "thigh_l": Vector3(4.0, 0.0, -2.0),
			"shin_r": Vector3(-10.0, 0.0, 0.0), "shin_l": Vector3(-8.0, 0.0, 0.0),
			"chest": Vector3(-1.0, 0.0, 0.0),
			"upper_arm_r": Vector3(2.0, 0.0, 3.0), "upper_arm_l": Vector3(2.0, 0.0, -3.0),
			"forearm_r": Vector3(8.0, 0.0, 0.0), "forearm_l": Vector3(8.0, 0.0, 0.0)}],
	]


## Sentado na vassoura (loop 2.4 s): quadril flexionado, pernas
## penduradas balancando leve (defasadas entre si), tronco com sway,
## bracos segurando o cabo a frente, chapeu/barba com lag. O `hips`
## desce 0.16 m: quem posiciona o visual no assento e o orquestrador.
static func sit_idle_keys() -> Array:
	var keys: Array = []
	for i: int in 9:
		var phase: float = float(i) / 8.0
		var sway: float = sin(TAU * phase)
		var breath: float = sin(TAU * phase + 0.9)
		var swing_r: float = sin(TAU * phase - 0.6)
		var swing_l: float = sin(TAU * phase - 1.5)
		keys.append([phase * 2.4, {
			"hips": Vector3(0.0, 2.0 * sway, 3.5 * sway),
			"hips_pos": Vector3(0.0, -0.16 + 0.014 * sway, 0.0),
			"spine": Vector3(-6.0, 0.0, 2.0 * sway),
			"chest": Vector3(-9.0 + 1.8 * breath, 0.0, 3.0 * sway),
			"HeadBone": Vector3(6.0, 5.0 * sin(TAU * phase + 1.2), -3.0 * sway),
			"HatBone": Vector3(3.0 * sin(TAU * phase - 0.8), 0.0, 2.5 * sway),
			"BeardBone": Vector3(4.0 * sin(TAU * phase - 1.1), 0.0, 0.0),
			"upper_arm_r": Vector3(52.0 + 3.0 * sway, 0.0, -12.0),
			"upper_arm_l": Vector3(52.0 - 3.0 * sway, 0.0, 12.0),
			"forearm_r": Vector3(24.0, 0.0, 0.0), "forearm_l": Vector3(24.0, 0.0, 0.0),
			"hand_r": Vector3(8.0, 0.0, 0.0), "hand_l": Vector3(8.0, 0.0, 0.0),
			"thigh_r": Vector3(80.0 + 7.0 * swing_r, 0.0, 9.0),
			"thigh_l": Vector3(80.0 + 7.0 * swing_l, 0.0, -9.0),
			"shin_r": Vector3(-76.0 + 12.0 * swing_r, 0.0, 0.0),
			"shin_l": Vector3(-76.0 + 12.0 * swing_l, 0.0, 0.0),
			"foot_r": Vector3(8.0 + 6.0 * swing_r, 0.0, 0.0),
			"foot_l": Vector3(8.0 + 6.0 * swing_l, 0.0, 0.0),
		}])
	return keys


## Agachado parado (loop 2.2 s), movido de `WizardAnimations` sem
## mudanca de pose.
static func crouch_idle_keys() -> Array:
	var keys: Array = []
	for i: int in 3:
		var phase: float = float(i) / 2.0
		var breath: float = sin(TAU * phase)
		keys.append([phase * 2.2, {
			"hips_pos": Vector3(0.0, -0.28 + 0.005 * breath, 0.02),
			"thigh_r": Vector3(68.0, 0.0, 6.0), "thigh_l": Vector3(68.0, 0.0, -6.0),
			"shin_r": Vector3(-86.0, 0.0, 0.0), "shin_l": Vector3(-86.0, 0.0, 0.0),
			"foot_r": Vector3(18.0, 0.0, 0.0), "foot_l": Vector3(18.0, 0.0, 0.0),
			"spine": Vector3(-14.0, 0.0, 0.0), "chest": Vector3(-16.0 - 1.5 * breath, 0.0, 0.0),
			"HeadBone": Vector3(14.0, 4.0 * breath, 0.0),
			"upper_arm_r": Vector3(34.0, 0.0, 6.0), "upper_arm_l": Vector3(34.0, 0.0, -6.0),
			"forearm_r": Vector3(14.0, 0.0, 0.0), "forearm_l": Vector3(14.0, 0.0, 0.0),
			"BeardBone": Vector3(3.0 * breath, 0.0, 0.0),
		}])
	return keys
