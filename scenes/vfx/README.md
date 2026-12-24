# VFX / Juice visual (Operação Nota 10 — Onda 1)

Efeitos 100% procedurais (malhas, materiais e textura radial gerados em
código; nenhum asset novo). Tuning único em `data/vfx/vfx_tuning.tres`
(`VfxTuningData`); cada efeito aceita outro Resource no export `tuning`.

## Árvore

```text
scenes/vfx/
  vfx_effect.gd            base: play/stop/is_playing/particle_budget/finished
  dust_puff.tscn           poeira de pouso (burst) + corrida (contínuo)
  tumble_stars.tscn        estrelas orbitando a cabeça no tombo (sem partículas)
  turbo_trail.tscn         rastro de fagulhas + speedlines do turbo
  ring_glow.tscn           aro emissivo pulsante + fagulhas do anel
  crate_impact.tscn        lascas de madeira + poeira do impacto de caixa
  abyss_return_splash.tscn coluna roxa + anel no chão do retorno do abismo
  camera_juice.tscn        shake (trauma) + FOV kick/boost, filho da Camera3D
  vfx_director.tscn        cola por sinais (não edita gameplay alheio)
  vfx_headless_check.gd    teste headless de todos os efeitos
data/vfx/
  vfx_tuning_data.gd       schema do tuning (cores, quantidades, shake/FOV)
  vfx_tuning.tres          instância padrão
```

Cada cena é um `Node3D` (CameraJuice é `Node`) cujo script monta os
emissores em `_ready`; os filhos têm nomes estáveis (`Burst`, `RunTrail`,
`Star0..N`, `Trail`, `Speedlines`, `Halo`, `Sparks`, `Chips`, `Dust`,
`Column`, `GroundRing`).

## API comum (VfxEffect)

- `play(intensity = 1.0)` dispara/reinicia (intensidade ~0.3 toque,
  1.0 normal, 2.0 pancada; em `TumbleStars` é a duração em segundos).
- `stop()`, `is_playing()`, `particle_budget()`, `signal finished(effect)`.
- `auto_free = true` libera o nó ao terminar (one-shots via diretor).

Específicos: `DustPuff.set_running(active, speed_ratio)`,
`TurboTrail.set_turbo(active, ratio)`, `RingGlow.set_idle_glow(active)`,
`CrateImpact.burst_along(normal, intensity)`,
`CameraJuice.add_shake(trauma)` / `kick_fov(graus)` /
`set_fov_boost(graus)` / `set_shake_scale(0..1.5)` (acessibilidade;
0 desliga o shake) / `bind(camera)` / `unbind()`.

O `CameraJuice` só mexe em `h_offset`/`v_offset`/`rotation.z`/`fov` da
`Camera3D` e restaura tudo ao decair/desligar — não briga com o
`ThirdPersonCamera` (que controla yaw/pitch/spring length).

## Orçamento de partículas

Teto de 48 por emissor (`max_particles_per_effect`, aplicado em
`scaled_amount`, que também aplica `quality_scale` do preset gráfico):
poeira 36, turbo 54 (36+18), anel 28, caixa 26, splash 40, estrelas 0 —
**184 no total se todos dispararem juntos**. Emissores contínuos usam
`amount_ratio` proporcional à intensidade/velocidade.

## Integração por sinais (sem editar gameplay)

Adicionar um `VfxDirector` ao mundo e ligar o que existir — cada
`bind_*` é opcional e só conecta se o sinal existir:

```gdscript
var director: VfxDirector = $VfxDirector
director.bind_wizard(wizard)   # tumble_started/ended + pouso/corrida
director.bind_arena(arena)     # ring_passed + body_returned
director.bind_broom(broom)     # anchor_engaged/released + rastro
director.bind_hands(hands)     # item_released -> impacto de caixa
director.bind_camera(camera)   # cria o CameraJuice (shake/FOV)
# Turbo não tem sinal no M0; quem lê o input chama:
director.set_turbo(turbo_ativo, ratio)  # rastro + FOV juntos
```

Mapa sinal → efeito:

| Sinal existente | Efeito |
| --- | --- |
| `WizardPlayer.tumble_started(dur, dir)` | estrelas por `dur`, poeira, shake 0.5, FOV −2.5° |
| `WizardPlayer.tumble_ended` | para as estrelas |
| `GreyboxArena.ring_passed(i, body)` | brilho do anel no corpo, FOV +2° |
| `GreyboxArena.body_returned(body, ponto)` | splash no ponto de retorno, shake 0.22 |
| `Broom.anchor_engaged/released` | poeira sob o casco, shake leve ao ancorar |
| `PlayerHands.item_released(body)` | impacto de caixa ∝ velocidade do corpo |
| polling do mago (`velocity`/`is_grounded`) | poeira de pouso ∝ queda; corrida ≥ 4.2 m/s |

Pouso/corrida usam polling porque o M0 não tem sinal de pouso; se um
sinal `landed(fall_speed)` nascer no gameplay, trocar o polling por ele
(`poll_locomotion = false` desliga). Spawns avulsos também estão
expostos: `play_dust_at`, `play_crate_impact_at`, `play_ring_glow_at`,
`play_splash_at` (todos one-shot com `auto_free`).

Nota de rede (M1): VFX são cosméticos locais — disparar a partir dos
sinais já replicados/host, sem trafegar partículas.

## Teste

```bash
godot --headless --path . --script res://scenes/vfx/vfx_headless_check.gd
```

Instancia e dispara cada efeito, confere orçamento, decaimento/restauração
do `CameraJuice` e o mapa de sinais do diretor com stubs dos sinais reais.
