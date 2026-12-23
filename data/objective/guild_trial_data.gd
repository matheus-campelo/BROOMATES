class_name GuildTrialData
extends Resource
## Tuning da Entrega da Guilda (objetivo do greybox M0, Onda 3): anéis
## com relógio e recompensa, carga no cesto pontuando e contador final.
## Números vivem em guild_trial.tres; ObjectiveDirector só aplica.

## Tempo da corrida, da decolagem ao pouso ancorado final (s).
@export var time_limit_s: float = 75.0
## Anel na ordem da sequência (1→2→3): pontos + fôlego no relógio.
@export var ring_points: int = 100
@export var ring_time_bonus_s: float = 3.0
## Anel fora de ordem conta, mas rende menos e não dá tempo.
@export var ring_out_of_order_points: int = 40
## Bônus final por segundo restante ao ancorar com os 3 anéis.
@export var time_bonus_points_per_s: int = 2
## Pancada de pouso duro: perde pontos (e a carga voa do cesto).
@export var hard_landing_penalty: int = 50
