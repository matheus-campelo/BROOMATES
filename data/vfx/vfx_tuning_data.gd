class_name VfxTuningData
extends Resource
## Tuning unico dos VFX procedurais (Operacao Nota 10, Onda 1).
##
## Instancia padrao: res://data/vfx/vfx_tuning.tres. Cada efeito aceita
## este Resource via export `tuning`; sem ele, usa os defaults da classe
## (identicos aos do .tres, que so sobrescreve o que divergir).
## Orcamento: nenhum efeito passa de `max_particles_per_effect`; a soma
## de todos os efeitos simultaneos fica abaixo de ~220 particulas.

@export_group("Orcamento")
## Teto duro aplicado na construcao de qualquer emissor.
@export_range(8, 96) var max_particles_per_effect: int = 48
## Preset grafico baixo: multiplica quantidades (0.5 = metade).
@export_range(0.25, 1.0) var quality_scale: float = 1.0

@export_group("Poeira (pouso/corrida)")
@export var dust_color: Color = Color(0.88, 0.72, 0.50, 0.7)
@export_range(4, 48) var dust_burst_amount: int = 22
@export_range(2, 32) var dust_run_amount: int = 16
@export var dust_lifetime_sec: float = 0.65
@export var dust_speed: float = 2.2
@export var dust_size: float = 0.55

@export_group("Estrelas do tombo")
@export var star_color: Color = Color(1.0, 0.70, 0.08, 1.0)
## Any higher and AgX washes the gold out to cream.
@export var star_energy: float = 0.5
@export_range(3, 8) var star_count: int = 5
@export var star_orbit_radius: float = 0.42
@export var star_orbit_speed_rad: float = 4.2
@export var star_size: float = 0.13
## Altura das estrelas acima da cabeca do mago.
@export var star_height: float = 0.45

@export_group("Turbo da vassoura")
@export var turbo_smoke_color: Color = Color(0.80, 0.97, 1.0, 0.8)
@export_range(4, 48) var turbo_smoke_amount: int = 16
@export var turbo_smoke_size: float = 0.8
@export_range(4, 48) var turbo_star_amount: int = 16
@export var turbo_star_size: float = 0.11
@export var turbo_line_color: Color = Color(1.0, 1.0, 1.0, 0.85)
@export_range(0, 32) var turbo_speedline_amount: int = 18
@export var turbo_lifetime_sec: float = 0.55
## How fast (m/s) the smoke and the stars are blown back.
@export var turbo_speed: float = 3.0
## FOV extra (graus) em turbo cheio, via CameraJuice.set_fov_boost().
@export var turbo_fov_deg: float = 7.0

@export_group("Canal do altar")
@export_range(4, 48) var altar_mote_amount: int = 16
@export var altar_mote_size: float = 0.07
@export var altar_mote_lifetime_sec: float = 1.3
@export_range(1, 6) var altar_wave_count: int = 3
## Waves of light per second, when the copy begins and when it ends.
@export var altar_wave_hz: Vector2 = Vector2(0.5, 1.6)

@export_group("Brilho do anel")
@export var ring_color: Color = Color(1.0, 0.72, 0.20, 1.0)
@export_range(4, 48) var ring_spark_amount: int = 28
@export var ring_radius: float = 1.15
@export var ring_tube: float = 0.055
@export var ring_pulse_sec: float = 0.55
@export var ring_idle_energy: float = 1.6
@export var ring_pulse_energy: float = 5.0

@export_group("Impacto fragil")
## How hard (m/s) a loose crate has to hit to spark (GDD 3.5).
@export var fragile_min_speed: float = 4.0
## A spark is born pale and cools down to this.
@export var fragile_spark_color: Color = Color(1.0, 0.30, 0.03, 1.0)
@export var fragile_spark_energy: float = 2.0
@export_range(4, 40) var fragile_spark_amount: int = 24
@export var fragile_spark_lifetime_sec: float = 0.42
@export var fragile_spark_speed: float = 7.5
## Length of the streak (m).
@export var fragile_spark_size: float = 0.42
@export var fragile_chip_color: Color = Color(0.72, 0.50, 0.30, 1.0)
@export_range(4, 40) var fragile_chip_amount: int = 14
@export_range(0, 24) var fragile_dust_amount: int = 10
@export var fragile_lifetime_sec: float = 0.7
@export var fragile_speed: float = 3.4
@export var fragile_chip_size: float = 0.07

@export_group("Splash do abismo")
@export var splash_color: Color = Color(0.55, 0.45, 1.0, 0.9)
@export_range(8, 48) var splash_amount: int = 40
@export var splash_lifetime_sec: float = 0.9
@export var splash_speed: float = 4.6
@export var splash_size: float = 0.18
@export var splash_ring_radius: float = 1.5

@export_group("Magias")
@export var spell_color: Color = Color(0.50, 0.24, 1.0, 0.95)
## The other way of a swap, to tell the two streams apart.
@export var spell_back_color: Color = Color(1.0, 0.52, 0.10, 0.95)
@export var spell_energy: float = 1.0
@export var push_color: Color = Color(0.12, 0.83, 1.0, 0.98)
@export var lift_color: Color = Color(0.33, 1.0, 0.68, 0.95)
@export var push_sec: float = 0.5
@export var swap_sec: float = 0.55
## About what the farthest thing takes to arrive.
@export var magnet_sec: float = 1.2
@export var magnet_color: Color = Color(0.93, 0.16, 0.14, 1.0)
@export var magnet_tip_color: Color = Color(0.96, 0.94, 0.88, 1.0)

@export_group("Camera juice (shake/FOV)")
## Deslocamento maximo do shake em trauma 1.0 (metros no h/v_offset).
@export var shake_max_offset: float = 0.14
## How fast (m/s) something has to hit to shake at trauma 1.0; slower, in proportion.
@export var shake_full_impact_mps: float = 10.0
## Rolagem maxima do shake em trauma 1.0 (graus).
@export var shake_max_roll_deg: float = 2.2
## Trauma por segundo de decaimento (1.0 -> 0 em ~1.4s).
@export var shake_decay_per_sec: float = 0.7
@export var shake_frequency_hz: float = 22.0
## Teto do FOV extra somando kick + boost sustentado (graus).
@export var fov_max_extra_deg: float = 12.0
## Velocidade de suavizacao do FOV (maior = mais rapido).
@export var fov_smooth_speed: float = 8.0


## Quantidade final de um emissor, ja com qualidade e teto aplicados.
func scaled_amount(base_amount: int) -> int:
	var scaled: int = int(round(float(base_amount) * quality_scale))
	return clampi(scaled, 1, max_particles_per_effect)


## Trauma, from 0 to 1, of a hit at that speed.
func trauma_of(speed_mps: float) -> float:
	return clampf(speed_mps / shake_full_impact_mps, 0.0, 1.0)
