# Áudio / Juice Sonoro Procedural (ONDA 1)

SFX 100% sintetizados em runtime — **nenhum asset externo, nenhum autoload**.
Cada som é uma receita (`SfxRecipeData`) renderizada uma vez por jogo aberto
(`SfxSynth.once`) num `AudioStreamWAV` mono 16-bit/22050 Hz e tocada por pool 3D.

## Árvore

```
AudioDirector (Node3D, audio_director.gd/.tscn)
├─ OneShotPool: 12x AudioStreamPlayer3D (criados no _ready, roubo do mais antigo)
└─ TurboLoop:   AudioStreamPlayer3D em loop com fade de volume/pitch
data/audio/sfx_bank.tres        # 29 receitas (tuning aqui, não no código)
data/audio/sfx_recipe_data.gd   # schema da receita
data/audio/sfx_bank_data.gd     # schema do banco
scenes/audio/sfx_synth.gd       # receita -> WAV (sweep/wobble/ruído/envelope)
scenes/audio/audio_binder.gd    # fiação de sinais (bind_world e afins)
scenes/audio/audio_locomotion_poller.gd # passo/pulo/pouso por polling
scenes/audio/audio_turbo_loop.gd # estado/fade do loop de turbo
scenes/audio/audio_sfx_check.gd # teste headless (ver abaixo)
```

## Sons (29) + camadas

| id | evento | caráter |
| --- | --- | --- |
| `footstep` | passos (4 variantes de ruído) | thump abafado, pitch pela velocidade |
| `jump` / `land` | pulo / pouso | sweep subindo / impacto grave (intensidade = queda) |
| `tumble` | tombo | 3 batidas decrescentes + raspagem |
| `hat_detach` / `beard_detach` | chapéu/barba soltam | boing de mola (agudo/grave) |
| `grab` / `throw` | agarrar / arremessar | pop de sucção / whoosh de ruído |
| `board` / `disembark` | embarcar / desembarcar | rangido de madeira + acomodação |
| `turbo_loop` | turbo da vassoura | vento + zumbido em loop contínuo (crossfade) |
| `ring_success` | anel sucesso | arpejo de sinos (3 notas) |
| `anchor` / `anchor_release` | pouso/âncora / soltar âncora | clank metálico + corrente / destrava |
| `abyss_return` | retorno do abismo | swell mágico ascendente |
| `seat_swap` | troca de assento em voo | deslize que sobe |
| `shield_up` / `shield_hit` | escudo erguido / absorveu a batida | tampa de vidro que sobe / tinido de vidro |
| `squawk` | cada pulo da isca | grito de galinha de borracha |
| `winch_fire` / `winch_catch` | gancho disparado / engatou | catraca com assobio que sobe / dois tinidos de metal |
| `crane_lock` | Modo Guindaste ligado | três notas que se acomodam |
| `arcane_horn` | Buzina Arcana | corneta grave de duas vozes |

Novos na Onda 3: `bell` (campainha do P2), `ui_click`/`ui_denied`/
`ui_confirm` (bus `UI`, via `play_ui`; negação de embarque e
superaquecimento do turbo disparam `ui_denied`) e `effort_light`/
`effort_grunt` (pulo, agarrar leve/pesado, arremesso, tombo — P1 e P2).
Camadas procedurais (`AudioMix`, sem receita): ambiência de mercado
(ruído filtrado + zumbido, bus `Ambience`) e música leve (pad
Am7–Fmaj7–Cmaj7–G6 + dedilhado, bus `Music`), com fade-in e ganho que
sobe um pouco com a velocidade do voo.

Níveis: pico normalizado por receita (0,62–0,88 = −4,2…−1,1 dBFS, teto
anti-clipping 0,89), `volume_db` por receita (−16…−5 dB) e headroom de
−3 dB do pool (`master_volume_db`). Buses `SFX`/`Ambience`/`Music`/`UI`/
`Voice` → `Master` em `assets/audio/default_bus_layout.tres`
(`project.godot`); `AudioMix.ensure_buses()` recria o que faltar.
LUFS integrado (−16, CONTRACTS §10) não foi medido — passe final M2.8.

## Integração mínima (passo do integrador — gameplay não foi editado)

1. Instanciar `scenes/audio/audio_director.tscn` como filho do `GameWorld`.
2. Chamar uma vez, de qualquer `_ready()` que já exista:

```gdscript
$AudioDirector.bind_world(self)  # a partir da raiz do game_world
# ou, de um filho (ex.: GreyboxArena): get_parent().get_node("AudioDirector").bind_world(get_parent())
```

`bind_world` liga P1 **e** P2 (mago/mãos/assento de cada um, idempotente),
por sinal (duck-typed): `tumble_started/ended`, `cosmetic_detached`,
`item_grabbed/released`, `cosmetic_reattached`, `boarded/disembarked` +
`board_denied/disembark_denied`, `anchor_engaged/released`,
`ring_passed`, `body_returned`. Passos/pulo/pouso/esforço por polling de
cada mago (`is_grounded`/`velocity`). O amount do turbo é a **velocidade**
normalizada (cruzeiro→máxima), nunca a carga: o sinal
`turbo_state_changed` só liga/desliga (e avisa superaquecimento).
Se um dia houver sinais de locomoção, trocar o polling por eles.

## API direta

```gdscript
audio.play_at(&"tumble", posicao_global, 1.0)   # intensidade 0.35..1.4
audio.play_footstep(posicao_global, speed_ratio)
audio.set_turbo(true, 0.8)                       # manual: auto_turbo = false
audio.sfx_played.connect(...)                    # gancho p/ legendas/NoiseSystem
```

Rede: áudio é local — cada peer toca a partir dos mesmos eventos replicados;
nunca RPC de som. `sfx_played` é o gancho natural para o `NoiseSystem`
(raio por id) e para legendas de acessibilidade (GDD §7) quando existirem.

## Teste

```bash
godot --headless --path . --script res://scenes/audio/audio_sfx_check.gd
# 198 asserts: >=10 sons, waveform distinta, pico <=0.89, RMS audível,
# disparo de cada som, loop de turbo com fade, binds no game_world real.
```

Auditoria humana pendente: ouvir no editor e ajustar receitas no
`sfx_bank.tres` (freq/duração/volume) — síntese é ponto de partida de juice,
não mixagem final.
