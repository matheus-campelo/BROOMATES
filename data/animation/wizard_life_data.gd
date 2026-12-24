class_name WizardLifeData
extends Resource
## Tuning da camada de vida da animacao do mago (passe de vida do M0.5):
## respiracao/sway (WizardBreathModifier), springs de chapeu/barba
## (WizardSecondaryModifier) e bracos (WizardArmModifier). Valores em
## graus/segundos; instancia padrao em wizard_life.tres.

@export_group("Respiracao e idle")
@export var breath_period_sec: float = 3.4
@export var breath_chest_deg: float = 2.6
@export var breath_hips_m: float = 0.008
@export var sway_period_sec: float = 5.1
@export var sway_hips_m: float = 0.014
@export var sway_roll_deg: float = 1.8
@export var head_wander_yaw_deg: float = 14.0
@export var head_wander_period_sec: float = 9.0
@export var idle_arm_micro_deg: float = 2.5
@export var weight_shift_period_sec: float = 7.3

@export_group("Movimento secundario (springs)")
@export var hat_spring_stiffness: float = 95.0
@export var hat_spring_damping: float = 7.5
@export var hat_accel_gain_deg: float = 1.15
@export var hat_yaw_gain_deg: float = 4.5
@export var hat_max_deg: float = 26.0
@export var beard_spring_stiffness: float = 70.0
@export var beard_spring_damping: float = 6.5
@export var beard_accel_gain_deg: float = 0.95
@export var beard_yaw_gain_deg: float = 3.5
@export var beard_max_deg: float = 20.0
@export var robe_lag_deg: float = 1.6
@export var secondary_idle_sway_deg: float = 1.4

@export_group("Bracos")
@export var arm_elbow_base_deg: float = 14.0
@export var arm_elbow_swing_deg: float = 12.0
@export var arm_lag_stiffness: float = 80.0
@export var arm_lag_damping: float = 8.0
@export var arm_follow_deg: float = 9.0
@export var hand_lag_deg: float = 7.0
@export var heavy_tremor_deg: float = 1.1
@export var heavy_tremor_hz: float = 7.0
@export var carry_bob_deg: float = 3.0
