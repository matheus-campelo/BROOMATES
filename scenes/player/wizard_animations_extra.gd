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

## Bend of an elbow around its own hinge, which is square to the arm of the model at rest
## and not one of the axes of a pose. `deg` is the part around X. `side`: 1 right, -1 left.
static func elbow(deg: float, side: float) -> Vector3:
	return Vector3(deg, 1.25 * deg * side, 0.0)

## Both arms alike: `pitch` to the front, `out` away from the body, `bend` of the elbows to
## the front and `up` to the sides, for hands in the air.
static func arms(pitch: float, out: float, bend: float, up: float = 0.0) -> Dictionary:
	return {"upper_arm_r": Vector3(pitch, 0.0, out), "upper_arm_l": Vector3(pitch, 0.0, -out),
		"forearm_r": elbow(bend, 1.0) + Vector3(0.0, 0.0, up),
		"forearm_l": elbow(bend, -1.0) - Vector3(0.0, 0.0, up)}

## Pouso: contato -> squash de joelhos abertos -> rebound -> neutro. `depth`
## escala a profundidade inteira (cabeca/chapeu/barba inclusos), `t_scale` os
## tempos (0,28 s normal, ~0,38 s duro; animator usa a mesma duracao). Os bracos
## vem do alto e caem depois do corpo.
static func land_keys(depth: float, t_scale: float, arm_pose: Dictionary) -> Array:
	var d: float = depth
	var keys: Array = [
		[0.0, {"hips_pos": Vector3(0.0, -0.015 * d, 0.0),
			"thigh_r": Vector3(20.0, 0.0, 6.0), "thigh_l": Vector3(12.0, 0.0, -6.0),
			"shin_r": Vector3(-30.0, 0.0, 0.0), "shin_l": Vector3(-22.0, 0.0, 0.0),
			"foot_r": Vector3(10.0, 0.0, 0.0), "foot_l": Vector3(10.0, 0.0, 0.0),
			"chest": Vector3(-6.0 * d, 0.0, 0.0), "HeadBone": Vector3(8.0 * d, 0.0, 0.0)},
			arms(-6.0, 34.0, 10.0, 44.0)],
		[0.11 * t_scale, {"hips_pos": Vector3(0.0, -0.1 * d, 0.015),
			"thigh_r": Vector3(56.0 * d, 0.0, 12.0), "thigh_l": Vector3(51.0 * d, 0.0, -12.0),
			"shin_r": Vector3(-84.0 * d, 0.0, 0.0), "shin_l": Vector3(-79.0 * d, 0.0, 0.0),
			"foot_r": Vector3(26.0 * d, 0.0, 0.0), "foot_l": Vector3(26.0 * d, 0.0, 0.0),
			"spine": Vector3(-10.0 * d, 0.0, 0.0), "chest": Vector3(-16.0 * d, 0.0, 0.0),
			"HeadBone": Vector3(16.0 * d, 0.0, 0.0), "HatBone": Vector3(10.0 * d, 0.0, 0.0),
			"BeardBone": Vector3(-8.0 * d, 0.0, 0.0)},
			arms(8.0 * d, 28.0, 18.0, 26.0)],
		[0.19 * t_scale, {"hips_pos": Vector3(0.0, 0.012, 0.0),
			"thigh_r": Vector3(14.0, 0.0, 4.0), "thigh_l": Vector3(10.0, 0.0, -4.0),
			"shin_r": Vector3(-20.0, 0.0, 0.0), "shin_l": Vector3(-16.0, 0.0, 0.0),
			"chest": Vector3(-1.0, 0.0, 0.0), "HeadBone": Vector3(-2.0, 0.0, 0.0),
			"HatBone": Vector3(-4.0, 0.0, 0.0), "BeardBone": Vector3(4.0, 0.0, 0.0)},
			arms(16.0, 2.0, 44.0)],
		[0.28 * t_scale, {"hips_pos": Vector3(0.0, -0.004, 0.0),
			"thigh_r": Vector3(6.0, 0.0, 2.0), "thigh_l": Vector3(4.0, 0.0, -2.0),
			"shin_r": Vector3(-10.0, 0.0, 0.0), "shin_l": Vector3(-8.0, 0.0, 0.0),
			"chest": Vector3(-1.0, 0.0, 0.0)},
			arms(0.0, -20.0, 26.0)]]
	return _with_arms(keys, arm_pose)

## Each key as [time, body, arms]; `held` takes the place of the arms that hold something.
static func _with_arms(keys: Array, held: Dictionary) -> Array:
	for key: Array in keys:
		var pose: Dictionary = key[1] as Dictionary
		pose.merge(key[2] as Dictionary)
		pose.merge(held, true)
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
			"upper_arm_r": Vector3(30.0 + 4.0 * sway2, 0.0, -14.0),
			"upper_arm_l": Vector3(30.0 - 4.0 * sway2, 0.0, 14.0),
			"forearm_r": elbow(24.0 + 4.0 * sway, 1.0),
			"forearm_l": elbow(24.0 - 4.0 * sway, -1.0)}
		pose.merge(arm_pose, true)
		keys.append([phase * 2.2, pose])
	return keys

## A leap: the arms fly up, one knee comes to the belly and the other leg trails.
static func jump_keys(arm_pose: Dictionary) -> Array:
	return _with_arms([
		[0.0, {"hips_pos": Vector3(0.0, -0.06, 0.0), "thigh_r": Vector3(28.0, 0.0, 3.0),
			"thigh_l": Vector3(-14.0, 0.0, -3.0), "shin_r": Vector3(-46.0, 0.0, 0.0),
			"shin_l": Vector3(-20.0, 0.0, 0.0), "chest": Vector3(-10.0, 0.0, 0.0)},
			arms(-24.0, -6.0, 34.0)],
		[0.18, {"hips_pos": Vector3(0.0, 0.02, 0.0), "thigh_r": Vector3(62.0, 0.0, 6.0),
			"thigh_l": Vector3(-16.0, 0.0, -6.0), "shin_r": Vector3(-78.0, 0.0, 0.0),
			"shin_l": Vector3(-42.0, 0.0, 0.0), "foot_r": Vector3(16.0, 0.0, 0.0),
			"foot_l": Vector3(20.0, 0.0, 0.0), "chest": Vector3(4.0, 0.0, 0.0),
			"HeadBone": Vector3(8.0, 0.0, 0.0), "HatBone": Vector3(8.0, 0.0, 0.0),
			"BeardBone": Vector3(10.0, 0.0, 0.0)},
			arms(26.0, 34.0, 8.0, 52.0)],
		[0.45, {"hips_pos": Vector3(0.0, 0.0, 0.0), "thigh_r": Vector3(44.0, 0.0, 8.0),
			"thigh_l": Vector3(4.0, 0.0, -8.0), "shin_r": Vector3(-56.0, 0.0, 0.0),
			"shin_l": Vector3(-36.0, 0.0, 0.0), "chest": Vector3(6.0, 0.0, 0.0)},
			arms(0.0, 40.0, 10.0, 40.0)]], arm_pose)

## Both arms draw circles, half a turn apart, while the legs pedal.
static func fall_keys(arm_pose: Dictionary) -> Array:
	var keys: Array = []
	for i: int in 9:
		var turn: float = TAU * float(i) / 8.0
		var s: float = sin(turn)
		var c: float = cos(turn)
		keys.append([0.1 * float(i), {
			"hips": Vector3(0.0, 0.0, -4.0 * c), "chest": Vector3(10.0, 0.0, 6.0 * s),
			"HeadBone": Vector3(10.0, 0.0, -7.0 * s), "HatBone": Vector3(14.0, 0.0, 4.0 * c),
			"BeardBone": Vector3(18.0, 0.0, 0.0),
			"thigh_r": Vector3(34.0 + 30.0 * s, 0.0, 10.0), "thigh_l": Vector3(34.0 - 30.0 * s, 0.0, -10.0),
			"shin_r": Vector3(-52.0 - 24.0 * c, 0.0, 0.0), "shin_l": Vector3(-52.0 + 24.0 * c, 0.0, 0.0),
			"foot_r": Vector3(20.0, 0.0, 0.0), "foot_l": Vector3(20.0, 0.0, 0.0)},
			{"upper_arm_r": Vector3(46.0 * s, 0.0, 40.0 + 20.0 * c),
			"upper_arm_l": Vector3(-46.0 * s, 0.0, -40.0 + 20.0 * c),
			"forearm_r": Vector3(14.0 - 16.0 * s, 0.0, 34.0 + 20.0 * c),
			"forearm_l": Vector3(14.0 + 16.0 * s, 0.0, -34.0 + 20.0 * c)}])
	return _with_arms(keys, arm_pose)

## Thrown off his feet, he drops flat, kicks and shakes his head, and gathers himself to get up.
static func tumble_keys() -> Array:
	var keys: Array = [
		[0.0, {"chest": Vector3(6.0, 0.0, 8.0), "HeadBone": Vector3(14.0, 0.0, -10.0),
			"upper_arm_r": Vector3(-88.0, 0.0, 40.0), "upper_arm_l": Vector3(-20.0, 0.0, -58.0),
			"forearm_r": Vector3(30.0, 0.0, 24.0), "forearm_l": Vector3(42.0, 0.0, -24.0),
			"thigh_r": Vector3(44.0, 0.0, 14.0), "thigh_l": Vector3(-18.0, 0.0, -10.0),
			"shin_r": Vector3(-56.0, 0.0, 0.0), "shin_l": Vector3(-24.0, 0.0, 0.0)}]]
	for i: int in 5:
		var side: float = 1.0 if i % 2 == 0 else -1.0
		var tired: float = 1.0 - 0.15 * float(i)
		keys.append([0.3 + 0.2 * float(i), {"hips_pos": Vector3(0.0, -0.11, 0.0),
			"chest": Vector3(-3.0, 0.0, -7.0 * side * tired), "HeadBone": Vector3(14.0, 18.0 * side * tired, 8.0 * side * tired),
			"HatBone": Vector3(8.0, 0.0, 10.0 * side * tired), "BeardBone": Vector3(10.0, 0.0, -8.0 * side * tired),
			"upper_arm_r": Vector3(-4.0 - 14.0 * side * tired, 0.0, 70.0), "upper_arm_l": Vector3(-4.0 + 14.0 * side * tired, 0.0, -70.0),
			"forearm_r": Vector3(22.0, 0.0, 20.0 + 20.0 * side * tired), "forearm_l": Vector3(22.0, 0.0, -20.0 + 20.0 * side * tired),
			"thigh_r": Vector3(16.0 - 12.0 * side * tired, 0.0, 20.0), "thigh_l": Vector3(16.0 + 12.0 * side * tired, 0.0, -18.0),
			"shin_r": Vector3(-46.0 - 40.0 * side * tired, 0.0, 0.0), "shin_l": Vector3(-46.0 + 40.0 * side * tired, 0.0, 0.0),
			"foot_r": Vector3(26.0, 0.0, 0.0), "foot_l": Vector3(26.0, 0.0, 0.0)}])
	keys.append_array([
		[1.3, {"hips_pos": Vector3(0.0, -0.08, 0.0), "chest": Vector3(-10.0, 0.0, 0.0),
			"HeadBone": Vector3(4.0, 0.0, 0.0),
			"thigh_r": Vector3(36.0, 0.0, 10.0), "thigh_l": Vector3(36.0, 0.0, -10.0),
			"shin_r": Vector3(-58.0, 0.0, 0.0), "shin_l": Vector3(-58.0, 0.0, 0.0)}.merged(
			arms(38.0, 26.0, 24.0))],
		[1.6, {"hips_pos": Vector3(0.0, -0.03, 0.0), "chest": Vector3(-6.0, 0.0, 0.0),
			"thigh_r": Vector3(18.0, 0.0, 6.0), "thigh_l": Vector3(18.0, 0.0, -6.0),
			"shin_r": Vector3(-28.0, 0.0, 0.0), "shin_l": Vector3(-28.0, 0.0, 0.0)}.merged(
			arms(18.0, -8.0, 22.0))]])
	return keys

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
