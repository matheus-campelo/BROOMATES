class_name SfxRecipeData
extends Resource
## Receita de um SFX sintetizado em runtime (sem asset externo).
## SfxSynth renderiza estes parametros num AudioStreamWAV mono 16-bit.
## Instancias vivem em data/audio/sfx_bank.tres; ajuste aqui, nao no codigo.

@export var id: StringName = &"sfx"
@export var display_name: String = "SFX"
## Written on the screen when it sounds in the world, for whoever plays without sound.
## Only what a player has to know about has one.
@export var caption: String = ""
## Recorded takes under assets/audio/. Empty: SfxSynth makes the sound from the numbers below.
@export var streams: Array[AudioStream] = []
@export_group("Saida")
@export_range(0.03, 4.0) var duration_sec: float = 0.3
## Pico apos normalizacao (0.89 ~= -1 dBFS: teto anti-clipping do banco).
@export_range(0.05, 0.89) var peak_target: float = 0.8
@export_range(-40.0, 0.0) var volume_db: float = -8.0
## Variacao aleatoria de pitch por disparo (fracao, ex.: 0.06 = +/-6%).
@export_range(0.0, 0.3) var pitch_jitter: float = 0.04
@export var loop: bool = false
## How many takes with other noise are made of it, for a sound heard many times in a row.
@export_range(1, 6) var takes: int = 1
@export_group("Tom (senoide + harmonicos)")
@export_range(0.0, 1.0) var tone_amount: float = 0.7
@export_range(20.0, 8000.0) var freq_start_hz: float = 440.0
@export_range(20.0, 8000.0) var freq_end_hz: float = 440.0
@export_range(0.0, 1.0) var harmonic_amount: float = 0.25
## Vibrato/boing: profundidade fracionaria e velocidade do wobble de freq.
@export_range(0.0, 0.9) var wobble_depth: float = 0.0
@export_range(0.0, 40.0) var wobble_hz: float = 0.0
## Arpejo: notas extras espacadas, cada uma multiplicando a frequencia.
@export_range(1, 6) var note_count: int = 1
@export_range(0.0, 0.5) var note_step_sec: float = 0.09
@export_range(0.5, 2.0) var note_ratio: float = 1.26
@export_group("Ruido (vento, impacto, raspagem)")
@export_range(0.0, 1.0) var noise_amount: float = 0.3
## Coeficiente do passa-baixa de 1 polo no inicio/fim (menor = mais abafado).
@export_range(0.01, 1.0) var noise_lowpass_start: float = 0.25
@export_range(0.01, 1.0) var noise_lowpass_end: float = 0.25
@export_group("Envelope")
@export_range(0.0, 1.0) var attack_sec: float = 0.004
## Expoente da queda (0 = sustentado/loop, maior = mais percussivo).
@export_range(0.0, 6.0) var decay_power: float = 1.6
## Batidas repetidas dentro do som (tombo, corrente da ancora).
@export_range(1, 6) var hit_count: int = 1
@export_range(0.0, 0.6) var hit_interval_sec: float = 0.16
