# Áudio

Todo som do jogo passa pelo autoload `AudioManager`; o contrato dele está em
`docs/CONTRACTS.md` §5.2. Os SFX são arquivos OGG de `assets/audio/`, feitos pelo
`tools/audio/build_sfx.py` e listados no banco (`docs/CONTRACTS.md` §10).

## Árvore

```
AudioManager (autoload/audio_manager.gd)
├─ Voice1..Voice32: AudioStreamPlayer3D (a mais antiga é reusada se todas tocam)
└─ AudioMix: 4 players de UI + AmbienceLoop + MusicLoop
AudioDirector (Node em arena_base.tscn): sinais da arena -> play_at/play_ui
Broom > TurboLoop: player próprio, pedido com player_on

data/audio/sfx_bank.tres        # arquivos e volume de cada som (tuning aqui, não no código)
data/audio/sfx_data.gd          # schema de um som
data/audio/sfx_bank_data.gd     # schema do banco
tools/audio/build_sfx.py        # faz e mede os OGG
scenes/audio/audio_mix.gd       # sons de tela, ambiência e música
scenes/audio/audio_director.gd  # quem escuta a arena
scenes/audio/audio_locomotion_poller.gd # passo/pulo/pouso por polling
scenes/audio/audio_turbo_loop.gd # volume/pitch do loop de turbo
scenes/audio/audio_sfx_check.gd # teste headless (ver abaixo)
```

## Sons + camadas

| id | evento | caráter |
| --- | --- | --- |
| `footstep` | passos (4 takes) | thump abafado, pitch pela velocidade |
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
| `hat_bounce` | chapéu ou barba (mais grave) bate no chão | feltro abafado com um leve elástico |
| `cargo_lost` | caixa escorrega do cesto | três batidas de madeira, mais agudas e secas que o tombo |
| `chute_open` | chapéu-paraquedas abre | pano que enche, com um tom que sobe |
| `ping_call` | um amigo sinaliza ou chama | três notas de sino que sobem; cada sinal muda o tom |
| `pocket_horn` | saudação arcana | dois toques curtos de corneta aguda |
| `pant` | mago sem fôlego | sopro curto e abafado |
| `fragile_impact` | sem evento ainda (M2.6) | vidro que trinca, quatro tinidos |
| `spring` | sem evento ainda (M3.9) | "boing" exagerado que balança |
| `spell_copy` | altar copiando a magia; para se a cópia for interrompida | seis notas que sobem com riscos de pena, nos 3 s da canalização |
| `spell_push` | Empurrão Telecinético | onda grave que desce, com sopro |
| `spell_swap` | Troca de Lugar, nos dois lugares | duas notas que sobem tremendo |
| `spell_float` | Levitação Instável, em quem flutua | quatro notas que sobem devagar |
| `spell_magnet` | Ímã Caótico, onde ele foi lançado | zumbido grave que sobe tremendo |
| `pigeon_dive` / `pigeon_steal` | o pombo mergulha / leva algo | arrulho que desce tremendo, com vento / arrulho que sobe com quatro batidas de asa |
| `inspector_whistle` | o Fiscal viu alguém para perseguir | trinado agudo de apito |
| `seizure_stamp` | carimbo de apreensão | duas batidas graves e secas |
| `mannequin_step` / `mannequin_grab` | o Manequim anda / agarra alguém | estalo duplo e seco de plástico / guincho que desce tremendo |
| `rift_whisper` | a Sombra de Fenda está na ilha | sopro grave que incha e some |
| `radio_chime` / `radio_voice` | a Rádio Fenda FM anuncia algo | ding-dong de duas notas / voz de alto-falante, sem palavras |

Também existem `bell` (campainha do P2), `ui_click`/`ui_denied`/`ui_confirm`
(bus `UI`, via `play_ui`; negação de embarque e superaquecimento do turbo
disparam `ui_denied`) e `effort_light`/`effort_grunt` (pulo, agarrar
leve/pesado, arremesso, tombo).
Camadas procedurais (`AudioMix`, sem arquivo): ambiência de mercado (ruído
filtrado + zumbido, bus `Ambience`) e música leve (pad Am7-Fmaj7-Cmaj7-G6 +
dedilhado, bus `Music`), com fade-in ao abrir o jogo e ganho que sobe um pouco
com a velocidade do voo. Com a Tempestade Arcana chegando (`set_storm`), a
ambiência sobe, fica mais aguda e distorce, e a música desafina.

Níveis: os arquivos saem nivelados (`docs/CONTRACTS.md` §10), `volume_db` por
som no banco, -3 dB de folga em tudo (`HEADROOM_DB`) e um limitador em -1 dBFS no
`Master` (`assets/audio/default_bus_layout.tres`).

Eco: os buses `Reverb*` e `Voice*` do layout, ligados pelas zonas dos módulos
(`docs/CONTRACTS.md` §5.2). Ajuste o eco de um lugar ali e a quantidade em
`scenes/world/acoustic_zone.gd`. O `VoiceMuffled` é a voz de quem está atrás
de uma porta fechada (§7.4).

O amount do turbo é a **velocidade** normalizada (deriva -> máxima), nunca a
carga: turbo preso contra a parede quase não soa.

Legendas: o som com `caption` também é escrito na tela, com uma seta para o
lado de onde veio o som (`docs/CONTRACTS.md` §5.2 e §7.8).

## Teste

```bash
godot --headless --path . --script res://scenes/audio/audio_sfx_check.gd
# os 8 essenciais; 17 sons de uma
# vez sem corte nem clipping; cada evento da arena com o som certo;
# as legendas de tombo, buzina, quebra, carga, Fiscal, Manequim e Sombra.
godot --headless --path . --script res://tests/sfx_files_check.gd
# cada arquivo do banco: toca, não estoura, o pico dos curtos e a emenda dos contínuos.
godot --headless --path . --script res://tests/acoustics_check.gd
# o eco de cada lugar, a voz atrás da porta fechada e o teto da mixagem com
# 4 jogadores e voz.
```

Falta ouvir com pessoas: ajuste o volume no `sfx_bank.tres` e o timbre na função
do som em `tools/audio/`.
