class_name WizardLifeData
extends Resource
## Tuning da camada de vida da animacao do mago (passe de vida do M0.5):
## respiracao/sway (WizardBreathModifier), springs de chapeu/barba/inclinacao
## (WizardSecondaryModifier) e bracos (WizardArmModifier). Valores em
## graus/segundos/metros. Defaults = comportamento real do jogo; a
## instancia `wizard_life.tres` grava todos os campos (sem override
## invisivel). `hat_max_deg`/`beard_max_deg` limitam a SAIDA do spring
## (overshoot incluso), nao so o alvo: 16/15 graus porque a aba de
## ~1,11 m e a barba longa clipam/leem gelatina acima disso.

@export_group("Respiracao e idle")
@export_range(1.0, 8.0, 0.1) var breath_period_sec: float = 3.4
@export_range(0.0, 8.0, 0.1) var breath_chest_deg: float = 3.3
@export_range(0.0, 0.05, 0.001) var breath_hips_m: float = 0.008
@export_range(1.0, 12.0, 0.1) var sway_period_sec: float = 5.1
@export_range(0.0, 0.06, 0.001) var sway_hips_m: float = 0.019
@export_range(0.0, 6.0, 0.1) var sway_roll_deg: float = 2.6
@export_range(0.0, 30.0, 0.5) var head_wander_yaw_deg: float = 14.0
@export_range(2.0, 20.0, 0.1) var head_wander_period_sec: float = 9.0
@export_range(0.0, 6.0, 0.1) var idle_arm_micro_deg: float = 3.5
@export_range(2.0, 15.0, 0.1) var weight_shift_period_sec: float = 7.3

@export_group("Movimento secundario (springs)")
@export_range(10.0, 300.0, 1.0) var hat_spring_stiffness: float = 95.0
@export_range(0.5, 30.0, 0.1) var hat_spring_damping: float = 8.0
@export_range(0.0, 4.0, 0.05) var hat_accel_gain_deg: float = 1.15
@export_range(0.0, 12.0, 0.1) var hat_yaw_gain_deg: float = 4.5
@export_range(1.0, 45.0, 0.5) var hat_max_deg: float = 16.0
@export_range(0.0, 2.0, 0.05) var hat_wind_gain_deg: float = 0.55
@export_range(0.0, 3.0, 0.05) var hat_vert_gain_deg: float = 0.7
@export_range(0.0, 8.0, 0.1) var gait_hat_amp_deg: float = 2.2
@export_range(10.0, 300.0, 1.0) var beard_spring_stiffness: float = 70.0
@export_range(0.5, 30.0, 0.1) var beard_spring_damping: float = 6.5
@export_range(0.0, 4.0, 0.05) var beard_accel_gain_deg: float = 0.95
@export_range(0.0, 12.0, 0.1) var beard_yaw_gain_deg: float = 3.5
@export_range(1.0, 45.0, 0.5) var beard_max_deg: float = 15.0
@export_range(0.0, 2.0, 0.05) var beard_wind_gain_deg: float = 0.85
@export_range(0.0, 3.0, 0.05) var beard_vert_gain_deg: float = 1.1
@export_range(0.0, 8.0, 0.1) var gait_beard_amp_deg: float = 3.2
## The body leans this many degrees into each m/s² of a start, a stop or a turn, and at the most.
@export_range(0.0, 2.0, 0.05) var lean_gain_deg: float = 0.5
@export_range(0.0, 20.0, 0.5) var lean_max_deg: float = 12.0
@export_range(10.0, 300.0, 1.0) var lean_spring_stiffness: float = 70.0
@export_range(0.5, 30.0, 0.1) var lean_spring_damping: float = 6.0
@export_range(0.0, 5.0, 0.1) var secondary_idle_sway_deg: float = 1.4

@export_group("Bracos")
@export_range(0.0, 30.0, 0.5) var arm_elbow_base_deg: float = 14.0
@export_range(0.0, 30.0, 0.5) var arm_elbow_swing_deg: float = 12.0
@export_range(10.0, 300.0, 1.0) var arm_lag_stiffness: float = 80.0
@export_range(0.5, 30.0, 0.1) var arm_lag_damping: float = 8.0
@export_range(0.0, 25.0, 0.5) var arm_follow_deg: float = 12.0
@export_range(1.0, 60.0, 0.5) var arm_output_max_deg: float = 38.0
@export_range(10.0, 90.0, 1.0) var arm_elbow_max_deg: float = 55.0
@export_range(0.0, 20.0, 0.5) var hand_lag_deg: float = 11.0
@export_range(0.0, 15.0, 0.5) var arm_seated_pitch_deg: float = 4.0
@export_range(0.0, 15.0, 0.5) var arm_seated_elbow_deg: float = 6.0
@export_range(0.0, 4.0, 0.1) var heavy_tremor_deg: float = 1.1
@export_range(1.0, 15.0, 0.1) var heavy_tremor_hz: float = 7.0
@export_range(0.0, 8.0, 0.1) var carry_bob_deg: float = 3.0

@export_group("Squash & stretch")
## Share of the height that a jump stretches at the most.
@export_range(0.0, 0.3, 0.01) var jump_stretch: float = 0.1
## Share of the height that a landing squashes, for each m/s of the fall and at the most.
@export_range(0.0, 0.05, 0.001) var land_squash_per_mps: float = 0.015
@export_range(0.0, 0.3, 0.01) var land_squash_max: float = 0.16
## Share of the height that each step stretches and squashes.
@export_range(0.0, 0.1, 0.005) var step_bounce: float = 0.02

@export_group("Rosto")
@export_range(0.5, 20.0, 0.1) var blink_every_min_sec: float = 2.4
@export_range(0.5, 20.0, 0.1) var blink_every_max_sec: float = 5.6
@export_range(0.05, 1.0, 0.01) var blink_sec: float = 0.18
## How long the O mouth and the grimace take to come and to go.
@export_range(0.01, 1.0, 0.01) var face_ease_sec: float = 0.1
## Falling faster than this opens the mouth: more than a step down a kerb.
@export_range(0.0, 20.0, 0.1) var face_fall_mps: float = 3.0

@export_group("Voz")
## RMS of a shout; a softer voice shakes less, in proportion.
@export_range(0.01, 1.0, 0.01) var voice_shout_rms: float = 0.3
@export_range(0.0, 30.0, 0.5) var voice_beard_deg: float = 14.0
@export_range(0.0, 20.0, 0.5) var voice_hat_deg: float = 5.0
@export_range(1.0, 20.0, 0.5) var voice_beard_hz: float = 8.0
@export_range(1.0, 20.0, 0.5) var voice_hat_hz: float = 11.0
