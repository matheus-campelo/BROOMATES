class_name WizardAnimationsExtra
extends RefCounted
## Poses nao-gait do mago (pouso, sentado, agachado, ar, tombo,
## recolher), separadas de `WizardAnimations` pelo teto de 250 linhas.
## Mesmo formato: Dictionary osso -> Vector3 em GRAUS nos eixos do mundo
## (frente -Z); X+ membro p/ frente, tronco p/ frente = X-. `hips_pos`
## = deslocamento (m) do hips; osso omitido = rest; chaves [tempo, pose].
## `arm_pose` (carry) sobrescreve os bracos da pose: segurar compoe com
## crouch/ar/pouso sem apagar o objeto das maos. Respiracao nao mora
## aqui (dono: breath modifier); chest e pose media constante.

## Pouso: contato -> squash -> rebound -> neutro. `depth` escala a
## profundidade inteira (cabeca/chapeu/barba inclusos), `t_scale` os
## tempos (0,28 s normal, ~0,38 s duro; animator usa a mesma duracao).
static func land_keys(depth: float, t_scale: float, arm_pose: Dictionary) -> Array:
	var d: float = depth
	var keys: Array = [
		[0.0, {"hips_pos": Vector3(0.0, -0.015 * d, 0.0),
			"thigh_r": Vector3(20.0, 0.0, 4.0), "thigh_l": Vector3(12.0, 0.0, -4.0),
			"shin_r": Vector3(-30.0, 0.0, 0.0), "shin_l": Vector3(-22.0, 0.0, 0.0),
			"foot_r": Vector3(10.0, 0.0, 0.0), "foot_l": Vector3(10.0, 0.0, 0.0),
			"chest": Vector3(-6.0 * d, 0.0, 0.0), "HeadBone": Vector3(8.0 * d, 0.0, 0.0),
			"upper_arm_r": Vector3(-18.0, 0.0, 30.0), "upper_arm_l": Vector3(-18.0, 0.0, -30.0),
			"forearm_r": Vector3(16.0, 0.0, 0.0), "forearm_l": Vector3(16.0, 0.0, 0.0)}],
		[0.11 * t_scale, {"hips_pos": Vector3(0.0, -0.085 * d, 0.015),
			"thigh_r": Vector3(44.0 * d, 0.0, 5.0), "thigh_l": Vector3(38.0 * d, 0.0, -5.0),
			"shin_r": Vector3(-60.0 * d, 0.0, 0.0), "shin_l": Vector3(-54.0 * d, 0.0, 0.0),
			"foot_r": Vector3(16.0, 0.0, 0.0), "foot_l": Vector3(16.0, 0.0, 0.0),
			"spine": Vector3(-10.0 * d, 0.0, 0.0), "chest": Vector3(-16.0 * d, 0.0, 0.0),
			"HeadBone": Vector3(12.0 * d, 0.0, 0.0), "HatBone": Vector3(10.0 * d, 0.0, 0.0),
			"BeardBone": Vector3(-8.0 * d, 0.0, 0.0),
			"upper_arm_r": Vector3(34.0 * d, 0.0, 14.0), "upper_arm_l": Vector3(34.0 * d, 0.0, -14.0),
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
			"forearm_r": Vector3(8.0, 0.0, 0.0), "forearm_l": Vector3(8.0, 0.0, 0.0)}]]
	for key: Array in keys:
		(key[1] as Dictionary).merge(arm_pose, true)
	return keys

## Sentado na vassoura (loop 2,4 s): pernas penduradas defasadas, sway
## do tronco, bracos no cabo. Hips desce 0,16 m (assento e do
## orquestrador). Chest constante: respiracao e do breath modifier.
static func sit_idle_keys() -> Array:
	var keys: Array = []
	for i: int in 9:
		var phase: float = float(i) / 8.0
		var sway: float = sin(TAU * phase)
		var swing_r: float = sin(TAU * phase - 0.6)
		var swing_l: float = sin(TAU * phase - 1.5)
		keys.append([phase * 2.4, {
			"hips": Vector3(0.0, 2.0 * sway, 3.5 * sway),
			"hips_pos": Vector3(0.0, -0.16 + 0.014 * sway, 0.0),
			"spine": Vector3(-6.0, 0.0, 2.0 * sway),
			"chest": Vector3(-9.0, 0.0, 3.0 * sway),
			"HeadBone": Vector3(6.0, 0.0, -3.0 * sway),
			"upper_arm_r": Vector3(52.0 + 3.0 * sway, 0.0, -12.0),
			"upper_arm_l": Vector3(52.0 - 3.0 * sway, 0.0, 12.0),
			"forearm_r": Vector3(24.0, 0.0, 0.0), "forearm_l": Vector3(24.0, 0.0, 0.0),
			"hand_r": Vector3(8.0, 0.0, 0.0), "hand_l": Vector3(8.0, 0.0, 0.0),
			"thigh_r": Vector3(80.0 + 7.0 * swing_r, 0.0, 9.0),
			"thigh_l": Vector3(80.0 + 7.0 * swing_l, 0.0, -9.0),
			"shin_r": Vector3(-76.0 + 12.0 * swing_r, 0.0, 0.0),
			"shin_l": Vector3(-76.0 + 12.0 * swing_l, 0.0, 0.0),
			"foot_r": Vector3(8.0 + 6.0 * swing_r, 0.0, 0.0),
			"foot_l": Vector3(8.0 + 6.0 * swing_l, 0.0, 0.0)}])
	return keys

## Agachado parado (loop 2,2 s, 9 chaves): troca de peso lateral, cabeca
## varrendo e micro-braco mantem vivo sem termo de respiracao no chest.
## (Bug antigo: 3 chaves em phase 0/0,5/1 com sin=0 => congelado.)
static func crouch_idle_keys(arm_pose: Dictionary) -> Array:
	var keys: Array = []
	for i: int in 9:
		var phase: float = float(i) / 8.0
		var sway: float = sin(TAU * phase)
		var sway2: float = sin(TAU * phase + 1.1)
		var pose: Dictionary = {
			"hips": Vector3(0.0, 3.0 * sway2, 2.5 * sway),
			"hips_pos": Vector3(0.012 * sway, -0.28 + 0.004 * sway2, 0.02),
			"thigh_r": Vector3(68.0 + 2.0 * sway, 0.0, 6.0),
			"thigh_l": Vector3(68.0 - 2.0 * sway, 0.0, -6.0),
			"shin_r": Vector3(-86.0 - 2.0 * sway, 0.0, 0.0),
			"shin_l": Vector3(-86.0 + 2.0 * sway, 0.0, 0.0),
			"foot_r": Vector3(18.0, 0.0, 0.0), "foot_l": Vector3(18.0, 0.0, 0.0),
			"spine": Vector3(-14.0, 0.0, 1.5 * sway), "chest": Vector3(-16.0, 0.0, 2.0 * sway),
			"HeadBone": Vector3(14.0 + 2.0 * sway2, 7.0 * sway2, -2.0 * sway),
			"upper_arm_r": Vector3(34.0 + 3.0 * sway2, 0.0, 6.0),
			"upper_arm_l": Vector3(34.0 - 3.0 * sway2, 0.0, -6.0),
			"forearm_r": Vector3(14.0 + 2.0 * sway, 0.0, 0.0),
			"forearm_l": Vector3(14.0 - 2.0 * sway, 0.0, 0.0)}
		pose.merge(arm_pose, true)
		keys.append([phase * 2.2, pose])
	return keys

static func jump_keys(arm_pose: Dictionary) -> Array:
	var keys: Array = [
		[0.0, {"hips_pos": Vector3(0.0, -0.06, 0.0), "thigh_r": Vector3(24.0, 0.0, 3.0),
			"thigh_l": Vector3(-14.0, 0.0, -3.0), "shin_r": Vector3(-38.0, 0.0, 0.0),
			"shin_l": Vector3(-20.0, 0.0, 0.0), "chest": Vector3(-8.0, 0.0, 0.0),
			"upper_arm_r": Vector3(-38.0, 0.0, 26.0), "upper_arm_l": Vector3(-38.0, 0.0, -26.0),
			"forearm_r": Vector3(12.0, 0.0, 0.0), "forearm_l": Vector3(12.0, 0.0, 0.0)}],
		[0.18, {"hips_pos": Vector3(0.0, 0.02, 0.0), "thigh_r": Vector3(38.0, 0.0, 4.0),
			"thigh_l": Vector3(6.0, 0.0, -4.0), "shin_r": Vector3(-52.0, 0.0, 0.0),
			"shin_l": Vector3(-30.0, 0.0, 0.0), "foot_r": Vector3(16.0, 0.0, 0.0),
			"foot_l": Vector3(20.0, 0.0, 0.0), "chest": Vector3(-4.0, 0.0, 0.0),
			"HeadBone": Vector3(6.0, 0.0, 0.0), "HatBone": Vector3(8.0, 0.0, 0.0),
			"BeardBone": Vector3(10.0, 0.0, 0.0),
			"upper_arm_r": Vector3(-64.0, 0.0, 38.0), "upper_arm_l": Vector3(-64.0, 0.0, -38.0)}],
		[0.45, {"hips_pos": Vector3(0.0, 0.0, 0.0), "thigh_r": Vector3(26.0, 0.0, 4.0),
			"thigh_l": Vector3(-6.0, 0.0, -4.0), "shin_r": Vector3(-34.0, 0.0, 0.0),
			"shin_l": Vector3(-18.0, 0.0, 0.0), "chest": Vector3(2.0, 0.0, 0.0),
			"upper_arm_r": Vector3(-30.0, 0.0, 44.0), "upper_arm_l": Vector3(-30.0, 0.0, -44.0),
			"forearm_r": Vector3(18.0, 0.0, 0.0), "forearm_l": Vector3(18.0, 0.0, 0.0)}]]
	for key: Array in keys:
		(key[1] as Dictionary).merge(arm_pose, true)
	return keys

static func fall_keys(arm_pose: Dictionary) -> Array:
	var keys: Array = []
	for i: int in 5:
		var phase: float = float(i) / 4.0
		var s: float = sin(TAU * phase)
		var pose: Dictionary = {
			"chest": Vector3(10.0, 0.0, 4.0 * s), "HeadBone": Vector3(12.0, 0.0, -5.0 * s),
			"HatBone": Vector3(14.0, 0.0, 3.0 * s), "BeardBone": Vector3(18.0, 0.0, 0.0),
			"upper_arm_r": Vector3(-70.0 + 34.0 * s, 0.0, 52.0),
			"upper_arm_l": Vector3(-70.0 - 34.0 * s, 0.0, -52.0),
			"forearm_r": Vector3(24.0, 0.0, 0.0), "forearm_l": Vector3(24.0, 0.0, 0.0),
			"thigh_r": Vector3(30.0 + 16.0 * s, 0.0, 8.0), "thigh_l": Vector3(30.0 - 16.0 * s, 0.0, -8.0),
			"shin_r": Vector3(-40.0, 0.0, 0.0), "shin_l": Vector3(-40.0, 0.0, 0.0),
			"foot_r": Vector3(24.0, 0.0, 0.0), "foot_l": Vector3(24.0, 0.0, 0.0)}
		pose.merge(arm_pose, true)
		keys.append([phase * 0.8, pose])
	return keys

static func tumble_keys() -> Array:
	return [
		[0.0, {"chest": Vector3(6.0, 0.0, 8.0), "HeadBone": Vector3(14.0, 0.0, -10.0),
			"upper_arm_r": Vector3(-88.0, 0.0, 40.0), "upper_arm_l": Vector3(-20.0, 0.0, -58.0),
			"forearm_r": Vector3(30.0, 0.0, 0.0), "forearm_l": Vector3(42.0, 0.0, 0.0),
			"thigh_r": Vector3(44.0, 0.0, 14.0), "thigh_l": Vector3(-18.0, 0.0, -10.0),
			"shin_r": Vector3(-56.0, 0.0, 0.0), "shin_l": Vector3(-24.0, 0.0, 0.0)}],
		[0.3, {"hips_pos": Vector3(0.0, -0.1, 0.0), "chest": Vector3(-4.0, 0.0, -6.0),
			"HeadBone": Vector3(18.0, 12.0, 8.0), "HatBone": Vector3(16.0, 0.0, 10.0),
			"BeardBone": Vector3(20.0, 0.0, -8.0),
			"upper_arm_r": Vector3(-12.0, 0.0, 74.0), "upper_arm_l": Vector3(28.0, 0.0, -66.0),
			"forearm_r": Vector3(18.0, 0.0, 0.0), "forearm_l": Vector3(26.0, 0.0, 0.0),
			"thigh_r": Vector3(18.0, 0.0, 20.0), "thigh_l": Vector3(30.0, 0.0, -16.0),
			"shin_r": Vector3(-30.0, 0.0, 0.0), "shin_l": Vector3(-48.0, 0.0, 0.0),
			"foot_r": Vector3(26.0, 0.0, 0.0), "foot_l": Vector3(26.0, 0.0, 0.0)}],
		[0.85, {"hips_pos": Vector3(0.0, -0.12, 0.0), "chest": Vector3(-2.0, 0.0, 5.0),
			"HeadBone": Vector3(10.0, -14.0, -6.0),
			"upper_arm_r": Vector3(6.0, 0.0, 68.0), "upper_arm_l": Vector3(-8.0, 0.0, -72.0),
			"forearm_r": Vector3(34.0, 0.0, 0.0), "forearm_l": Vector3(14.0, 0.0, 0.0),
			"thigh_r": Vector3(24.0, 0.0, 22.0), "thigh_l": Vector3(12.0, 0.0, -20.0),
			"shin_r": Vector3(-42.0, 0.0, 0.0), "shin_l": Vector3(-26.0, 0.0, 0.0)}],
		[1.3, {"hips_pos": Vector3(0.0, -0.08, 0.0), "chest": Vector3(-10.0, 0.0, 0.0),
			"HeadBone": Vector3(4.0, 0.0, 0.0),
			"upper_arm_r": Vector3(38.0, 0.0, 30.0), "upper_arm_l": Vector3(38.0, 0.0, -30.0),
			"forearm_r": Vector3(20.0, 0.0, 0.0), "forearm_l": Vector3(20.0, 0.0, 0.0),
			"thigh_r": Vector3(36.0, 0.0, 10.0), "thigh_l": Vector3(36.0, 0.0, -10.0),
			"shin_r": Vector3(-58.0, 0.0, 0.0), "shin_l": Vector3(-58.0, 0.0, 0.0)}],
		[1.6, {"hips_pos": Vector3(0.0, -0.03, 0.0), "chest": Vector3(-6.0, 0.0, 0.0),
			"upper_arm_r": Vector3(18.0, 0.0, 12.0), "upper_arm_l": Vector3(18.0, 0.0, -12.0),
			"thigh_r": Vector3(18.0, 0.0, 6.0), "thigh_l": Vector3(18.0, 0.0, -6.0),
			"shin_r": Vector3(-28.0, 0.0, 0.0), "shin_l": Vector3(-28.0, 0.0, 0.0)}]]

static func pickup_keys() -> Array:
	return [
		[0.0, {}],
		[0.22, {"hips_pos": Vector3(0.0, -0.13, 0.03), "spine": Vector3(-16.0, 0.0, 0.0),
			"chest": Vector3(-20.0, 0.0, 0.0), "HeadBone": Vector3(16.0, 0.0, 0.0),
			"thigh_r": Vector3(34.0, 0.0, 4.0), "thigh_l": Vector3(34.0, 0.0, -4.0),
			"shin_r": Vector3(-44.0, 0.0, 0.0), "shin_l": Vector3(-44.0, 0.0, 0.0),
			"upper_arm_r": Vector3(72.0, 0.0, -4.0), "upper_arm_l": Vector3(72.0, 0.0, 4.0),
			"forearm_r": Vector3(8.0, 0.0, 0.0), "forearm_l": Vector3(8.0, 0.0, 0.0),
			"BeardBone": Vector3(-8.0, 0.0, 0.0)}],
		[0.38, {"hips_pos": Vector3(0.0, -0.1, 0.02), "spine": Vector3(-12.0, 0.0, 0.0),
			"chest": Vector3(-14.0, 0.0, 0.0), "HeadBone": Vector3(10.0, 0.0, 0.0),
			"thigh_r": Vector3(26.0, 0.0, 4.0), "thigh_l": Vector3(26.0, 0.0, -4.0),
			"shin_r": Vector3(-34.0, 0.0, 0.0), "shin_l": Vector3(-34.0, 0.0, 0.0),
			"upper_arm_r": Vector3(58.0, 0.0, -6.0), "upper_arm_l": Vector3(58.0, 0.0, 6.0),
			"forearm_r": Vector3(30.0, 0.0, 0.0), "forearm_l": Vector3(30.0, 0.0, 0.0)}],
		[0.55, {}]]
