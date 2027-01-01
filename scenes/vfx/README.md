# VFX / Juice visual (Operação Nota 10 — Onda 1)

Efeitos 100% procedurais (malhas, materiais e textura radial gerados em
código; nenhum asset novo). Tuning único em `data/vfx/vfx_tuning.tres`
(`VfxTuningData`); cada efeito aceita outro Resource no export `tuning`.

## Árvore

```text
scenes/vfx/
  vfx_effect.gd            base: play/stop/is_playing/particle_budget/finished
  vfx_dust_puff.tscn       poeira de pouso (burst) + corrida (contínuo)
  vfx_tumble_stars.tscn    estrelas orbitando a cabeça no tombo (sem partículas)
  vfx_broom_turbo.tscn     fumaça + estrelas do turbo e linhas de vento
  vfx_fan_gust.tscn        rajada do ventilador industrial, com a linha de vento do turbo
  vfx_altar_channel.tscn   anéis e cristais que sobem o altar durante a cópia
  ring_glow.tscn           aro emissivo pulsante + fagulhas do anel
  vfx_fragile_impact.tscn  faíscas + lascas de madeira + poeira do impacto frágil
  fragile_hits.gd          diz quando e onde uma caixa solta bate acima de 4 m/s
  abyss_return_splash.tscn coluna roxa + anel no chão do retorno do abismo
  squash_stretch.gd        estica o modelo do mago no salto e achata no pouso
  vfx_swarm.gd             muitas cópias de uma malha, cada uma no seu lugar e cor
  lost_value.tscn          valor em moedas que a batida tirou do item
  cargo_burst.tscn         tiras de papel na entrada, saída ou queda da carga
  spell_push_wave.tscn     aros que abrem e riscos na direção da mira
  spell_swap_beads.tscn    contas que cruzam entre os dois lugares da Troca de Lugar
  spell_float_aura.tscn    mola de três aros sob os pés e faíscas que sobem
  spell_magnet_field.tscn  ímã sobre quem lança, aros que fecham e limalha em espiral
  camera_juice.tscn        shake (trauma) + FOV kick/boost, filho da Camera3D
  vfx_director.tscn        cola por sinais (não edita gameplay alheio)
  vfx_headless_check.gd    teste headless de todos os efeitos
data/vfx/
  vfx_tuning_data.gd       schema do tuning (cores, quantidades, shake/FOV)
  vfx_tuning.tres          instância padrão
```

Cada cena é um `Node3D` (CameraJuice é `Node`) cujo script monta os
emissores em `_ready`; os filhos têm nomes estáveis (`Burst`, `RunTrail`,
`Star0..N`, `Smoke`, `Stars`, `Speedlines`, `Shards`, `Wave0..N`, `Halo`,
`Sparks`, `Chips`, `Dust`, `Column`, `GroundRing`, `Rings`, `Streaks`, `Beads`,
`Ring`, `Motes`, `Lines`, `Flecks`).

## API comum (VfxEffect)

- `play(intensity = 1.0)` dispara/reinicia (intensidade ~0.3 toque,
  1.0 normal, 2.0 pancada; em `TumbleStars` e `SpellFloatAura` é a duração
  em segundos).
- `stop()`, `is_playing()`, `particle_budget()`, `signal finished(effect)`.
- `auto_free = true` libera o nó ao terminar (one-shots via diretor).

Específicos: `DustPuff.set_running(active, velocity)`,
`BroomTurbo.set_turbo(active, ratio)` (fumaça e estrelas) e
`set_speed_ratio(ratio)` (linhas de vento), `FanGust.set_blowing(active)`, `AltarChannel.set_progress(0..1)`
a cada frame, `RingGlow.set_idle_glow(active)`,
`FragileImpact.burst_along(normal, intensity)`,
`TumbleStars.wearer` (o `WizardVisual` cuja cabeça as estrelas seguem),
`SpellPushWave.sweep(aim, reach_m)`, `SpellSwapBeads.cross_to(other)`,
`SpellMagnetField.pull_in(bodies, reach_m)`,
`CameraJuice.add_shake(trauma)` / `kick_fov(graus)` /
`set_fov_boost(graus)` / `set_shake_scale(0..1.5)` / `bind(camera)` /
`unbind()`. `camera_shake=false` na seção `[accessibility]` de
`user://settings.cfg` desliga o shake (`docs/CONTRACTS.md` §8).

## Quanto a câmera treme

`VfxTuningData.trauma_of(m/s)` vale para tudo: uma batida a 10 m/s
(`shake_full_impact_mps`) é o trauma inteiro, e as mais lentas são
proporcionais. O mago treme a própria câmera no pouso e no tombo, que soma 0,35
à força do empurrão. O resto passa por `VfxDirector.feel_hit(velocidade, ponto)`,
que desconta a distância: inteiro até 8 m, nada a partir de 20 m.

O `CameraJuice` só mexe em `h_offset`/`v_offset`/`rotation.z`/`fov` da
`Camera3D` e restaura tudo ao decair/desligar — não briga com o
`ThirdPersonCamera` (que controla yaw/pitch/spring length).

## Orçamento de partículas

Teto de 48 por emissor (`max_particles_per_effect`, aplicado em
`scaled_amount`, que também aplica `quality_scale` do preset gráfico):
poeira 38, turbo 50 (16+16+18), anel 28, impacto frágil 48, splash 40, altar 16,
estrelas, magias e cesto 0 — **220 no total se todos dispararem juntos**.
Cada ventilador que sopra soma mais 16. Emissores contínuos usam
`amount_ratio` proporcional à intensidade/velocidade.

## Integração por sinais (sem editar gameplay)

Adicionar um `VfxDirector` ao mundo e ligar o que existir — cada
`bind_*` é opcional e só conecta se o sinal existir:

```gdscript
var director: VfxDirector = $VfxDirector
director.bind_wizard(wizard)   # tumble_started/ended + pouso/corrida
director.bind_arena(arena)     # ring_passed + body_placed
director.bind_broom(broom)     # anchor_engaged/released + rastro
director.bind_camera(camera)   # cria o CameraJuice (shake/FOV)
# Turbo não tem sinal no M0; quem lê o input chama:
director.set_turbo(turbo_ativo, ratio)  # rastro + FOV juntos
```

Mapa sinal → efeito:

| Sinal existente | Efeito |
| --- | --- |
| `WizardPlayer.tumble_started(dur, dir)` | estrelas por `dur`, poeira, FOV −2.5° (o shake é do próprio mago) |
| `WizardPlayer.tumble_ended` | para as estrelas |
| `GreyboxArena.ring_passed(i, body)` | brilho do anel no corpo, FOV +2° |
| `GreyboxArena.body_placed(body, ponto, FELL)` | splash no ponto de retorno, shake 0.22 |
| `Broom.anchor_engaged/released` | poeira sob o casco, shake ∝ descida ao ancorar |
| `BroomCargo.cargo_deposited`, `cargo_retrieved` | papel dourado entra no cesto, papel verde sobe na retirada |
| `BroomCargo.cargo_spilled` | uma rajada por derramamento; no convidado, `cargo_slid(false)` ou `hard_landing` com carga |
| `LootItem.chipped(coins)` | `−X$` com a perda do item, sem recalcular o preço |
| `Broom.impact_wobble(speed)` | shake ∝ batida, hitstop a partir de 4 m/s |
| polling das caixas soltas (grupo `grabbable`) | impacto frágil ∝ batida acima de 4 m/s, no ponto do contato, com um quinto do shake |
| polling do mago (`velocity`/`is_grounded`) | poeira de pouso ∝ queda; corrida ≥ 6.0 m/s (andar, a 5.2, não levanta) |

Pouso/corrida usam polling porque o M0 não tem sinal de pouso; se um
sinal `landed(fall_speed)` nascer no gameplay, trocar o polling por ele
(`poll_locomotion = false` desliga). Spawns avulsos também estão
expostos: `play_dust_at`, `play_fragile_impact_at`, `play_ring_glow_at`,
`play_splash_at` e, para qualquer outra cena, `spawn(cena, posição)` (todos
one-shot com `auto_free`).

O impacto frágil também é polling: a caixa de um convidado é uma cópia que
nunca colide, então `body_entered` só existiria no host. O `FragileHits` lê a
velocidade de cada caixa solta em 3 ticks e só avisa quando a mudança passa de
`fragile_min_speed` e a empurra para longe de algo encostado nela. Arremesso,
corda do guincho e retorno à arena mudam a velocidade sem nada encostado.
O limite de 4 m/s é do tuning; soltar da mão não solta mais lascas.

Nota de rede (M1): VFX são cosméticos locais — disparar a partir dos
sinais já replicados/host, sem trafegar partículas.

`SpellSync.show_cast` também chama `WizardCast` no esqueleto local ou remoto.
As mãos que carregam, ajudam ou leem não largam a pose para lançar magia.
O gesto não altera a hora do acerto, e o efeito do alvo continua mesmo sem mãos livres.

## Teste

```bash
godot --headless --path . --script res://scenes/vfx/vfx_headless_check.gd
godot --headless --path . --script res://tests/cast_pose_check.gd
godot --headless --path . --script res://tests/cargo_feedback_check.gd
```

Instancia e dispara cada efeito, confere orçamento, decaimento/restauração
do `CameraJuice` e o mapa de sinais do diretor com stubs dos sinais reais.
