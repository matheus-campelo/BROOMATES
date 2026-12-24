class_name ComicThresholdsCheck
extends RefCounted
## Limiares puros da falha comica (colisao/vento/yaw), extraidos de
## comic_failure_objective_check.gd pelo teto de 250 linhas do CI.
## Recebe o Callable de assert da suite para nao duplicar contadores.

static func run(check: Callable) -> void:
	var data: BroomData = load(
		"res://data/brooms/apprentice_broom.tres") as BroomData
	var impact: BroomImpact = BroomImpact.new()
	check.call(impact.classify_collision(Vector3(5.4, 0, 0), 5.0, data) \
		== BroomImpact.Kind.NONE, "colisao 5,4 m/s: nada voa")
	check.call(impact.classify_collision(Vector3(5.5, 0, 0), 5.0, data) \
		== BroomImpact.Kind.HAT, "colisao 5,5 m/s: chapeu voa")
	check.call(impact.classify_collision(Vector3(7.0, 0, 0), 5.0, data) \
		== BroomImpact.Kind.BEARD, "colisao 7,0 m/s: barba tambem voa")
	check.call(impact.classify_collision(Vector3(0, -2.4, 0), 0.5, data) \
		!= BroomImpact.Kind.HARD_LANDING, "descida 2,4 m/s: pouso seguro")
	check.call(impact.classify_collision(Vector3(0, -3.2, 0), 0.5, data) \
		== BroomImpact.Kind.HARD_LANDING, "descida total 3,2: pouso duro")
	check.call(impact.classify_collision(Vector3(0, -3.2, 0), 5.0, data) \
		!= BroomImpact.Kind.HARD_LANDING, "descida longe do chao nao e pouso")
	var fired: bool = false
	for i: int in 40:
		fired = impact.update_wind(1.0 / 60.0, true, 9.0, 1.0, data) or fired
	check.call(fired, "vento: turbo+guinada cheia sustentados arrancam chapeu")
	var gentle: BroomImpact = BroomImpact.new()
	var fired_gentle: bool = false
	for i: int in 120:
		fired_gentle = gentle.update_wind(
			1.0 / 60.0, true, 9.0, 0.4, data) or fired_gentle
	check.call(not fired_gentle, "vento: curva suave no turbo nao arranca")
	var yaw_turbo_rad: float = deg_to_rad(data.yaw_rate_deg) \
		* data.turbo_yaw_factor
	var radius: float = data.max_speed / yaw_turbo_rad
	check.call(radius < 10.0,
		"yaw turbo: raio de curva %.1f m cabe na arena 40 m" % radius)

