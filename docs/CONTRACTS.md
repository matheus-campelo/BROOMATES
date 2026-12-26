# CONTRATOS TÉCNICOS — BROOMMATES

Este documento trava os contratos de baixo nível do **Godot 4.7.2-stable** (versão pinada, ver `docs/DEPENDENCIES.md`) entre sessões de IA e módulos independentes.  
Fonte superior de design: [`docs/GDD.md`](GDD.md) (**v3.2**; v3.1 preservada no histórico do Git).

> **Regra de manutenção:** Qualquer PR que adicione ou altere **Collision Layers**, **Input Actions**, **Node Groups**, schemas de **Resource** ou sinais de **Autoload** **DEVE atualizar este arquivo no mesmo PR**.

---

## 1. Collision Layers 3D (Layers 1–16)

| Layer | Nome | Descrição |
| :---: | --- | --- |
| 1 | `world_static` | Piso, paredes, prateleiras, doca, Ilha-Base, módulos estáticos |
| 2 | `player` | Corpos dos magos (`CharacterBody3D`) |
| 3 | `broom` | Vassoura compartilhada (`RigidBody3D`) |
| 4 | `grabbable_loot` | Itens físicos coletáveis e o Grimório (`RigidBody3D`) |
| 5 | `detached_props` | Chapéu e barba soltos no tombo (`RigidBody3D`, `detached_prop.tscn`) |
| 6 | `enemy` | Pombo Mutante, Fiscal da Guilda, Manequim |
| 7 | `trap_hazard` | Áreas/corpos de armadilhas (Ventilador, Mina de Mola, Esteira, §7.13), a tábua da gangorra (§7.14) e os destroços da travessia (§4.5) |
| 8 | `interactable` | Altares de transcrição, terminais diegéticos, portas, placas de peso |
| 9 | `winch_target` | Alvos válidos de engate do guincho (baús de balão, âncoras, loot pesado, mago de paraquedas aberto, §7.6). Quem pega um alvo na mão ou guarda no cesto o tira desta layer; o `Marker3D` `HookPoint` do alvo, se houver, é onde o gancho prende |
| 10 | `vision_occluder` | Geometria opaca usada no raycast de LOS da cabeça do mago (Manequim) |
| 11 | `metal_magnetic` | Objetos metálicos soltos que o **Ímã Caótico** puxa (§7.9): loot com `is_metal`, carrinhos e minas. Quem pega um deles na mão ou guarda no cesto o tira desta layer, como na 9 |
| 12–16 | *(reservado)* | Não utilizar sem atualizar este documento |

### Matriz de Colisão Recomendada (Collision Mask)

| Entidade | Layer(s) | Mask (colide/detecta) | Observações |
| --- | --- | --- | --- |
| Mundo estático | `1` *(+ `10` se opaco)* | — | Paredes e prateleiras bloqueiam LOS do Manequim. Vidro ou gelo sólido fica num corpo só dele, sem a `10`, como o `Ice` da câmara fria. Disciplina cobrável: módulo de ilha (M3.2/M3.3) só está pronto com geometria opaca também na layer `10` e teste de LOS do M3.8 passando — contrato sem teste vira decoração |
| Mago (`wizard_player`) | `2` *(+ `9` com o paraquedas aberto)* | `1, 2, 3, 4, 6, 7, 8` | Empurra/sofre impacto de outros magos e inimigos. Em cima de um deles o mago não é levado junto: `platform_floor_layers` deixa de fora as layers 2 e 6 |
| Vassoura (`broom`) | `3` | `1, 2, 3, 4, 6, 7` | Passageiros travados no assento ignoram colisão com o próprio casco |
| Loot físico (`loot_item`) | `4` *(+ `11` se metálico, `9` se rebocável)* | `1, 2, 3, 4, 6, 7` | Dano por impacto acima de 4 m/s |
| Caixa compartilhada (`shared_crate`) | `4, 9` | `1, 2, 3, 4, 6, 7` | Loot rebocável do M1.4 (§7.5), ainda sem dano |
| Carrinho de mercado (`shopping_cart`) | `4, 9, 11` | `1, 2, 3, 4, 6, 7` | Uma caixa pesada de metal, que não é loot (§7.5) |
| Grimório (`grimoire`) | `4, 9` | `1, 2, 3, 4, 6, 7` | Uma caixa como as outras (§7.7). Perdido, fica sem layer nenhuma até a próxima noite |
| Poste de amarração (`mooring_post`) | `1, 9` | nenhuma | Alvo fixo: o guincho puxa a vassoura até ele |
| Altar de transcrição (`spell_altar`) | `1, 8, 10` | nenhuma | Sólido e opaco. Quem procura o altar usa o grupo `spell_altars`, não a física |
| Chapéu/Barba soltos | `5` | `1` | Quicam apenas no cenário (evita travar mago/vassoura); Pombo e armadilhas detectam via `Area3D`. Os dos outros magos também ficam na `5`, mas só o dono os pega |
| Inimigos (`BaseEnemy`) | `6` | `1, 2, 3, 4, 7` | Tira do caminho o loot e as caixas, sem quebrar nada (§7.15). A Sombra de Fenda não fica em layer nenhuma e não colide com nada |
| Pombo Mutante (`pigeon`) | `6` | `1, 3, 7` | Voa por cima de magos e loot sem tocar neles. O `Area3D` `Hurt` dele, sem layer e com mask `4`, sente o que é arremessado nele. O que ele rouba acha pelos grupos `detached_cosmetic` e `grabbable`, não pela física |
| Ventilador (`industrial_fan`) e Esteira (`conveyor`) | `1, 7, 10` | nenhuma | Sólidos e opacos. A esteira leva o que toca nela |
| Mina de mola (`spring_mine`) | `7, 11` | `1, 3, 4, 6, 7` | Corpo solto de metal, que só o Ímã Caótico move (§7.13): sem a `2`, nenhum mago a empurra. Sai da `7` enquanto dispara |
| Vento do ventilador e gatilho da mina | `7` | `2, 3, 4, 5, 6` | Afetam magos, inimigos, chapéus e loot |
| Placas de peso (`WeightPad`) | `8` | `2, 4, 6` | O que pesa: magos, inimigos e caixas soltas (§7.14) |
| Pontas da gangorra (`WeightPad`) | `7` | `2, 4, 6` | A baixa vê também a `5`, porque arremessa os chapéus |
| Porta das placas (`weight_plate_door`) e porta sem energia (`power_door`) | `1, 10` | nenhuma | As duas folhas são o mesmo `Shutter`. A das placas procura quem está embaixo dela nas layers `2, 3, 4, 6` |
| Tábua da gangorra (`launch_seesaw`) | `7` | nenhuma | Sai da `7` por 0,1 s quando vira, para não prender quem ela arremessa. O pé dela fica nas layers `1` e `10` |
| Destroços da travessia (`DebrisField`) | `7` | nenhuma | `AnimatableBody3D` que giram devagar. A vassoura bate neles como em qualquer parede (§4.1) |
| Raycast LOS Manequim (`HeadSight`) | *(consulta)* | `1, 6, 10` | Origem na **cabeça do mago** — nunca no frustum da câmera. Param o olhar a `10` e outro inimigo; o que só tem a `1`, como vidro e gelo, ele atravessa (§7.15) |
| Raio do Ímã Caótico | *(consulta)* | `11`, e `1` para a parede | Raio de 10 m em volta de quem lança; parede no meio impede |
| Mira e gancho do guincho | *(consulta)* | `1, 9` | Alcance de 14 m a partir do nariz da vassoura; parede ou outra carga no meio impede |

---

## 2. Input Map (`project.godot` `[input]`)

Nenhuma ação deve ser lida por tecla hardcoded em scripts de gameplay; use sempre os nomes canônicos abaixo.

> **Codificado no S0.3:** todas as ações abaixo (teclado/mouse **e gamepad**) já existem no `[input]` do `project.godot`, e os nomes das layers da §1 já estão em `[layer_names]`. Alterar contrato = alterar este documento e o `project.godot` no mesmo PR.

### 2.1 Ações padrão (M1+ online / jogador local)

| Ação | Uso |
| --- | --- |
| `move_forward`, `move_back`, `move_left`, `move_right` | Locomoção a pé (`CharacterBody3D`) |
| `jump` | Salto / escalar borda baixa |
| `sprint` | Corrida (consome estamina e emite ruído de 6m) |
| `crouch` | Agachar |
| `grab_interact` | Agarrar item, soltar, interagir com altar/terminal, embarcar na vassoura |
| `throw_use` | Carregar arremesso (segurar para força) ou, com um item de uso na mão, usá-lo em vez de arremessar (§7.10) |
| `inspect_grimoire` | Erguer Grimório e aproximar câmera sobre o ombro |
| `inspect_contract` | Erguer Contrato da Guilda (cota/noite) sem pausar |
| `cast_spell` | Disparar magia selecionada do Grimório |
| `spell_cycle_next`, `spell_cycle_prev` | Alternar magia equipada no Grimório |
| `broom_yaw_left`, `broom_yaw_right` | Direção lateral da vassoura (Assento 1) |
| `broom_pitch_up`, `broom_pitch_down` | Altitude da vassoura; no assento do acelerador, `broom_pitch_up` acelera e `broom_pitch_down` não faz nada (conforme tabela de assentos) |
| `broom_thrust`, `broom_brake` | Turbo ou freio (conforme tabela de assentos) |
| `broom_action_primary` | Verbo ativo do assento (Escudo ou Isca; o Guincho, no assento 2 da dupla) |
| `broom_winch` | Dispara o gancho do guincho e solta o que ele segura (assento do guincho) |
| `broom_crane` | Liga e desliga o Modo Guindaste (assento da direção) |
| `broom_horn` | Buzina Arcana (Assento 1 em grupo de 4; atrai a 25 m quem ouve, §5.5, e espanta os pombos, §7.15) |
| `broom_seat_swap` | Trocar de assento na vassoura em voo |
| `broom_flight_mode` | Troca o voo da dupla, com a vassoura ancorada (protótipo do M2.0a, §4.4) |
| `voice_ptt` | Push-to-talk do VoIP por proximidade (M1) |
| `voice_mute_toggle` | Mutar/desmutar microfone local (M1) |
| `ping_wheel` | Roda de sinais, com a saudação arcana dentro dela, para jogar sem microfone (§2.4, §7.8). De paraquedas aberto, chama os amigos (§7.6) |
| `pause_menu` | Pausa/configurações (Esc / Start) — único menu em tela cheia permitido, fora da ação |
| `camera_left`, `camera_right`, `camera_up`, `camera_down` | Rotação da câmera no stick direito (gamepad); no mouse, o movimento do mouse gira a câmera direto, sem ação |

### 2.2 Split local exclusivo do M0 (2 jogadores no mesmo PC)

Prefixar ações locais do greybox M0 com `p1_` e `p2_` (ex.: `p1_yaw_left`, `p1_yaw_right`, `p1_turbo`, `p2_alt_up`, `p2_alt_down`, `p2_winch`, `p2_interact`, `p2_bell`, `p2_grab`, `p2_crouch`, `p2_move_*`, `p2_jump`, `p2_sprint`, `p2_throw`, `p2_camera_*`), mantendo as ações canônicas prontas para o `PlayerInput` em rede no M1. Codificado no `project.godot`: p1 = A/D + W + Shift ou gamepad **0** (stick esquerdo + RT); p2 = setas ↑/↓ + Enter ou gamepad **1** (stick esquerdo + X). **Devices (Onda 3):** todo evento de gamepad das ações canônicas é `device=0` (jogador local 1) e o das ações `p2_*` é `device=1` — `device=-1` em gamepad quebra o split (os dois controles disparam a mesma ação: o E compartilhado embarcava os dois). Teclado/mouse mantêm `device=-1` (não se aplica). **Tecla própria por jogador:** embarque/desembarque é `grab_interact` (E) só do P1 e `p2_interact` (Enter contextual: embarca/desembarca perto/ancorado, ajuda parceiro tombado perto, freia sentado em voo via `p2_winch` na mesma tecla, pula longe) só do P2; **assento amarrado ao jogador** (`SeatController.preferred_seat_index` + `BroomCrew.claim(occupant, preferred)`): P1 só Seat1, P2 só Seat2, mesmo embarcando primeiro. Sentado, `p2_bell` ([,] / Y do gamepad 1) é a campainha cômica do Assento 2 (som/VFX, sem efeito no voo; a Buzina Arcana é da partida em rede, §7.3). A vassoura não lê `Input.*`: lê os campos `seat_*` do snapshot do ocupante (ver §2.2, snapshot completo). Divisão implementada no M0.3 (tabela de grupo de 2 do GDD §3.2): **Assento 1 (p1)** = direção yaw/roll (`p1_yaw_left/right`) + acelerador (`broom_pitch_up`; o P2, quando está nesse assento, usa `p2_alt_up`) + Turbo (`p1_turbo`); **Assento 2 (p2)** = altitude (`p2_alt_up/down`), com hover ao soltar. O verbo do Assento 2 no GDD é o guincho (`p2_winch`), que só entra no M1.4 (Modo Guindaste proibido no M0) — **decisão M0.3:** no M0 `p2_winch` é **freio/âncora manual** do P2 (segurar zera a velocidade alvo; perto do chão e devagar, ancora na hora), para o P2 não ficar morto no gate. O treino no mesmo PC continua assim: guincho, Modo Guindaste e Buzina Arcana são da partida em rede (M1.4, §7.3). **Propulsão (M2.22):** de mãos soltas a vassoura deriva para frente (`drift_speed`), o acelerador vai até `cruise_speed` sem gastar turbo e o turbo vai até `max_speed`. **Âncora automática:** chão a ≤0,75 m da origem, velocidade <1,6 m/s e sem input de subida por 0,25 s; solta segurando `p2_alt_up` (>0,3) ou via `break_anchor()` (eventos/inimigos). **Carga no M0 (ligada em jogo, Onda 3):** `BroomCargo` (filho da vassoura) guarda caixas depositadas pelo verbo de agarrar perto da vassoura ancorada (E do P1, [,] do P2), trava no `CargoAnchor`, publica `set_cargo(kg, lateral_m)` (kg = `mass × 5`, lateral pelo lado do depositante, slots = `cargo_slots`) e o tilt de carga entorta o roll; tirar é F do P1 / [,] do P2 de mãos livres perto do cesto. Loot do M2.6 entra pela mesma API.

**P2 a pé no split (Onda 3 arquitetura, sem driver):** P1 e P2 são o **mesmo** `WizardPlayer`; muda o perfil do `PlayerInput` (`local_player_index`: 0 = canônico/gamepad 0, 1 = `p2_*`/gamepad 1), quem é dono de câmera/HUD (`owns_presentation`, só P1 na tela compartilhada) e a base de movimento do P2 (`movement_reference_path` → câmera do P1). Física, estamina, agachar, mãos e tombo são os mesmos componentes nos dois. **Snapshot completo** (`InputSnapshot`/`PlayerInput.make_snapshot()`/`inject_snapshot_data()`, 31 campos serializáveis): movimento/olhar, sprint/agachar/pulo, interagir, agarrar, arremessar, campainha, eixos `seat_yaw`/`seat_alt`, `seat_turbo`/`seat_brake`, verbo/troca de assento, troca de voo e verbos de Grimório/voz/ping. Ele não viaja pela rede quando o mago está a pé: vai o lugar, nunca a tecla (§7.2). Sentado na vassoura da partida em rede, vão os eixos do assento e as intenções (§7.3). **Árbitro único** (`InteractionArbiter`, prioridade −5 após a amostragem do `PlayerInput` em −10): único nó que decide o verbo do toque; `PlayerHands`/`SeatController` são executores sem leitura de `Input` (sem `consume_interact`/carimbo). P1: E unificado (segurando guarda/solta; livre, alvo mais perto vence; sentado desembarca/nega), F tira do cesto ou carrega arremesso. P2: `,`/`p2_grab` só mãos/cesto (sentado = campainha), Enter/`p2_interact` contextual (ajuda > embarque; longe é pulo, sentado em voo é freio), `.` agacha, `/` corre, `M` arremessa, setas andam na base da câmera do P1.

**Tecla M é P2-only no split:** `p2_throw` fica no `M` (prompt acima); `voice_mute_toggle` (canônica M1, sem uso no M0) saiu do `M` para o `N` no `project.godot` para não disparar junto com o arremesso do P2 — gamepad ← inalterado.

### 2.3 Estados de input (overlaps intencionais)

Várias teclas/botões servem a duas ações conforme o estado do mago. Isso só é seguro com a máquina de estados declarada — o `InputGate` (`scenes/player/input_gate.gd`) deixa passar **só** as ações do estado atual, e `tests/input_states_check.gd` cobre cada transição com teclas e botões reais:

| Estado | Ações ativas | Overlaps resolvidos aqui |
| --- | --- | --- |
| A pé | locomoção, `jump`, `sprint`, `crouch`, `grab_interact`, `throw_use`, grimório/contrato, magias, ping, voz | Shift=`sprint`, Ctrl=`crouch`, F=`throw_use`, R=`spell_cycle_next`, RT=`cast_spell`, X=`grab_interact` |
| Sentado (assento) | eixos/verbos do assento (`broom_*`), `broom_seat_swap`, ping, voz; locomoção/mãos/magias desligadas | W=`broom_pitch_up` (sobe ou acelera, conforme o assento), Shift=`broom_thrust`, Ctrl=`broom_brake`, F=`broom_action_primary`, R=`broom_seat_swap`, clique=`broom_winch`, Espaço=`broom_crane`, K=`broom_flight_mode`, Back=`broom_flight_mode`, RT=turbo, A=`broom_crane`, RB=`broom_winch`, X=verbo do assento em voo e desembarque com a vassoura ancorada |
| Tombo/caído | ping, voz; demais ações ignoradas até levantar | nenhum verbo dispara durante o tombo |
| Caindo no abismo (§7.6) | as de quem está a pé, ou as do tombo se caiu tombado; `ping_wheel` chama os amigos | nenhum: o mago plana com o direcional e o que tem na mão continua com ele |
| Inspecionando Grimório/Contrato (`READING`) | locomoção, `jump`, `sprint`, `crouch`, `inspect_grimoire`, `inspect_contract`, ping, voz; mãos e magias desligadas. Vale enquanto a tecla está apertada, a pé; soltar volta ao estado anterior, sem pausar | F, E, R e RT ficam mudos com a folha na mão; a câmera aproxima sobre o ombro, sem menu em tela cheia |

Regra: transição de estado cancela ações contínuas do estado anterior (turbo, canalização, arremesso carregado) — nenhum input "vaza" entre estados. Overlap novo sem linha nesta tabela não entra.

O que estava segurado na hora de embarcar, desembarcar, trocar de assento ou trocar de voo só volta a valer depois de solto: correr para a vassoura segurando W não a faz subir.
Quem tomba a pé e se levanta continua andando com a tecla que não soltou.
O clique que devolve o mouse ao jogo, ao fechar o painel de voz ou depois do Esc, só faz isso: não dispara o guincho nem arremessa.
Quem abre o Grimório ou o Contrato andando continua andando, e o mago fica de costas para a câmera enquanto lê.
O Contrato abre com as mãos livres ou com algo leve nelas; com uma caixa pesada, o HUD diz para soltá-la.
Com a roda de sinais aberta (§2.4) o mago continua obedecendo no estado em que está: só a câmera para, porque o mouse e o stick direito apontam na roda. O botão que envia ou fecha a roda só faz isso.

### 2.4 Gamepad (paridade obrigatória)

Toda ação canônica tem binding de gamepad no `project.godot` com `device=0` e toda ação `p2_*` com `device=1` (layout Xbox como referência; Godot mapeia os demais): stick esquerdo move/pilota, stick direito gira a câmera (`camera_*`), A pula, B agacha, X agarra/verbo do assento, Y grimório, Back contrato, LB/RB alternam magia, LT arremessa/freia, RT conjura/turbo, sentado A paira a vassoura e RB dispara o guincho, Back troca o voo da dupla, D-pad ↑ buzina, → troca de assento, ↓ push-to-talk, ← mute, RS roda de pings, Start pausa. Funcionalidade nova sem binding de gamepad não está pronta. Remapeamento pelo jogador é pós-MVP (configurações em `user://settings.cfg`, §8).

**Menus:** usam as ações `ui_*` do Godot.
`ui_accept` (Enter, Enter do teclado numérico, Espaço, A) e `ui_cancel` (Esc, B) estão regravadas no `project.godot` porque, de fábrica, as duas não têm botão de gamepad.
Elas aceitam qualquer controle (`device=-1`): no menu ainda não existe jogador 1 e jogador 2.

**Roda de sinais na partida em rede (M2.13):** segurar `ping_wheel` (V, RS) abre a roda, o mouse ou o stick direito aponta e soltar envia.
Um toque rápido deixa a roda aberta para quem não consegue segurar e apontar ao mesmo tempo: aí V, RS, o clique ou A enviam, e Esc ou B fecham.
Soltar ou confirmar sem apontar para nada fecha sem enviar.
Os textos do meio da roda seguem o último aparelho usado.
A roda abre a pé, no assento e caído, e fecha sozinha se o mago cai no abismo.

**Voz na partida em rede (M1.5):** `voice_ptt` (T, D-pad ↓) fala enquanto estiver apertado, só no modo de segurar para falar.
`voice_mute_toggle` (N, D-pad ←) desliga e liga o microfone, e funciona em qualquer estado do mago, inclusive no tombo.
`pause_menu` (Esc, Start) abre e fecha o painel de voz no canto da arena, e a partida continua atrás dele.
Com o painel aberto, `ui_cancel` ou um clique fora dele também fecha, o mago não lê os controles e o D-pad só anda pelo painel.
O M4.6 junta esse painel ao menu de pausa.

**Voz na sala (M2.21):** T e D-pad ↓ também seguram para falar, e N desliga e liga o microfone.
O botão com o estado do microfone, ou Start, abre os mesmos ajustes, e Esc, B ou um clique fora os fecha.
Com eles fechados, Esc e B saem da sala.
No gamepad o mudo fica nos ajustes, porque o D-pad ← anda entre os botões.

---

## 3. Node Groups

| Grupo | Quem entra | Quem consulta |
| --- | --- | --- |
| `players` | `wizard_player.tscn`, `remote_wizard.tscn` (mago de outro computador, §7.2) | Inimigos, armadilhas, câmara fria, âncora |
| `asleep` | `remote_wizard.tscn` a bordo cujo jogador caiu (§7.2) | Tripulação da vassoura |
| `broom` | `broom.tscn` | Magos, guincho, extração |
| `grimoire` | `grimoire.tscn` | `GreyboxArena` (a queda, §7.7), `CrewPrompts`, Fiscal da Guilda, balança arcana |
| `grabbable` | `loot_item.tscn`, `grimoire.tscn` (§7.7), `shared_crate.tscn` e `shopping_cart.tscn` (§7.5) | Mãos físicas do mago, faíscas da batida (`VfxDirector`, §7.5) |
| `detached_cosmetic` | `detached_prop.tscn` (chapéu/barba soltos) | Pombo Mutante, recolha pelo mago |
| `enemies` | `base_enemy.tscn` e as cenas derivadas dela, menos a Sombra de Fenda (§7.15) | Magias |
| `mannequins` | `mannequin.tscn` | O mago, que anda sem tirar os olhos dele (§7.15) |
| `warding_lights` | O `OmniLight3D` de `lantern.tscn` e o do `cursed_toaster.tscn` | A Sombra de Fenda, que eles atrasam até onde iluminam (§7.15), e o `Blackout`, que apaga as outras luzes da ilha (§7.11) |
| `lent_lanterns` | `lent_lantern.tscn` | `Blackout` (§7.11), que as recolhe no fim da noite |
| `noise_listeners` | `base_enemy.tscn` e as cenas derivadas dela, menos a Sombra de Fenda, ou qualquer `Node3D` com `hear_noise` (§5.5) | `NoiseSystem` |
| `enemy_ground` | `Route` (a ilha com os módulos da noite), `TrapSync`, `PuzzleSync` e o `NoWayForEnemies` de cada mina | Por onde os inimigos andam e voam (`EnemySync/Ground` e `EnemySync/Air`, §7.15) |
| `pigeon_claws` | As garras de cada `pigeon.tscn` (`PigeonClaws`) | O pombo, para não roubar o que outro já levou |
| `spell_altars` | `spell_altar.tscn` | `GrimoireSync` (§7.7), `CrewPrompts`, `NightEnemies` (§7.15) |
| `module_connectors` | `Marker3D` de encaixe nos módulos de ilha | `IslandLayout` (§7.12) |
| `interactable` | `Interactable` (§12.1), na layer 8: o que um mago a pé usa com E ou X | `InteractionArbiter`, `ArenaPrompts` |
| `loot_spots` | `Marker3D` na ilha, cada um o lugar de uma peça; há mais lugares do que peças | `LootSync` (§7.10) |
| `trap_spots` | `Marker3D` no chão dos módulos, com 1,7 × 4 m livres ao longo do `-Z` dele, 2,4 m de altura no meio e nenhum `loot_spots` ou `cart_spots` até 6,5 m à frente. A armadilha não toca nem sopra as placas e a gangorra (§7.14) | `TrapSync` (§7.13) |
| `mines` | `spring_mine.tscn` | `TrapSync` (§7.13) |
| `sky_chests` | Os `LootItem` da arena que penduram de balões na travessia, depois de todos os outros | `SkyChests` (§4.5) |
| `fans` e `conveyors` | `industrial_fan.tscn` e `conveyor.tscn` | Os testes |
| `nest_spots` | `Marker3D` nos módulos, a pelo menos 2 m do chão, com algo sólido embaixo e espaço para um pombo sentado (1,7 × 1,7 × 1,6 m) | `NightEnemies` (§7.15), só os que ficam a até 3 m do chão |
| `gust_spots` | `Marker3D` na borda do estacionamento, a 3 m do chão, com o `-Z` para dentro da ilha. À frente, chão em toda a largura e em todo o alcance da rajada; `gust_aside_m` atrás, só o abismo | `EdgeGusts` (§7.11), que põe as nuvens da Ventania em três deles |
| `mannequin_spots` | `Marker3D` no chão da câmara fria, com o `-Z` virado para uma porta e 1,2 × 1,2 × 2 m livres, onde nenhuma armadilha alcança | `NightEnemies`, que põe o Manequim de Vitrine em um deles (§7.15) |
| `seesaw_spots` | `Marker3D` no chão das caixas, embaixo do teto rasgado, com 1,44 × 3,8 m livres ao longo do `-Z` dele e o céu aberto em cima | `PuzzleSync` (§7.14) |
| `high_altar_spots` | `Marker3D` no teto das caixas, a 4,86 m do chão, com lugar para um altar. Da gangorra até ele, por cima, não há nada sólido | `PuzzleSync` (§7.14) |
| `plate_door_spots` | `Marker3D` na única porta do escritório do cofre, com o `-Z` para fora e 3,56 × 3,28 × 0,7 m livres | `PuzzleSync` (§7.14). As duas placas de fora ficam no módulo vizinho, e todo módulo com porta norte tem lugar para elas |
| `cold_rooms` | A raiz do módulo da câmara fria | `MarketLight` (§10) |
| `locked_spots` | `Marker3D` atrás de cada `power_door.tscn` | `LootSync` (§7.10) |
| `carts` | `shopping_cart.tscn` | `LootSync` (§7.10) |
| `cart_spots` | `Marker3D` na ilha, um para cada carrinho, já virado para onde ele fica | `LootSync` (§7.10) |
| `running_generators` | `GeneratorMotor`, só enquanto está ligado | `PowerDoor` (§12.1) |
| `broom_stands` | `broom_stand.tscn` | `BroomShop` (§7.10) |
| `cosmetic_stands` | `cosmetic_stand.tscn` | `Wardrobe` (§7.11) |
| `radios` | O `Radio` da Ilha-Base e o do estacionamento, cada um com um `Visual` (`Node3D`) e um `News` (`Label3D`) | `RadioFenda` (§7.16) |
| `balloon_chests` | Os baús-balão da travessia, quando existirem (M2.11). Hoje ninguém está nele | `NightSale`, que anota quantos havia na saída da vassoura (§8.1) |

**Metas de item agarrável (contrato):** no `RigidBody3D` do grupo `grabbable`, `heavy: bool` (default `false`; na cena, `metadata/heavy = true`) decide peso nas mãos/animação (`PlayerHands`) e valor base no cesto; `score_value: int` opcional vence o base (pesada 150 / leve 50); `integrity: float`, de 0 a 1 (default 1), multiplica o valor; `tool: bool` (default `false`) diz que `throw_use` usa o item em vez de arremessar, e quem a escreve é o `LootItem`; `title: String` (default "caixa") é o nome no aviso de pegar do que não é loot. Quem lê e escreve valor e integridade é o `ItemWorth` (`scenes/objects/item_worth.gd`): `points_of`, `integrity_of`, `set_integrity`. O `LootItem` (§7.10) escreve todas a partir do `ItemData`; ausência = leve, 50 e inteiro, nunca erro.

---

## 4. Schemas de `Resource` (`data/`)

Todos os arquivos de configuração são scripts `class_name` que estendem `Resource`, salvos como `.tres` em `data/`.

| Classe | Pasta | Campos principais (tipagem estrita) |
| --- | --- | --- |
| `SpellData` | `data/spells/` | `id: StringName`, `display_name: String`, `theme: StringName` (`&"everyday"` \| `&"post_apoc"`), `base_value: int`, `cooldown: float`, `max_charges: int`, `noise_radius: float`, `scene_effect: PackedScene` |
| `ItemData` | `data/items/` | `id: StringName`, `display_name: String`, `base_value: int`, `weight_kg: float`, `requires_two_hands: bool`, `is_metal: bool`, `is_scrap: bool`, `is_shiny: bool`, `impact_damage_speed: float`, `noise_on_carry: float`, `noise_on_break: float`, `noise_on_use: float`, `spawn_weight: float`, `mesh_scene: PackedScene` |
| `BroomData` | `data/brooms/` | `id: StringName`, `display_name: String`, `cost: int`, `cargo_slots: int`, `max_speed: float`, `stability: float`, `wind_resistance: float`, `winch_strength: float`, `drift_speed: float`, `cruise_speed: float`, `vertical_speed: float`, `yaw_rate_deg: float`, `base_mass_kg: float`, `crew_member_mass_kg: float`, `lift_accel: float`, `forward_accel: float`, `turbo_drain_per_s: float`, `turbo_regen_per_s: float`, `turbo_recover_charge: float`, `turbo_yaw_factor: float`, `impact_wobble_speed: float`, `hat_detach_impact_speed: float`, `beard_detach_impact_speed: float`, `hat_wind_speed: float`, `hat_wind_time_s: float`, `hard_landing_speed: float`, `hard_landing_tumble_s: float`, `shield_time_s: float`, `shield_cooldown_s: float`, `bait_throw_speed: float`, `bait_life_s: float`, `horn_cooldown_s: float`, `cargo_spill_speed: float`, `winch_aim_cos: float` (cosseno do ângulo da mira do guincho, §4.2), `kit: PackedScene` (as peças postas na vassoura simples para virar esta), `pitch: String` (o que a oficina escreve dela) |
| `CrewSeats` | `data/brooms/crew_seats.tres` | `solo: Array[BroomSeatData]` (Treino Livre, um assento só), `group_2`, `group_3`, `group_4`, `diagonal`/`split` (dupla nos outros dois voos, §4.4). Um arquivo só para todos os modelos, porque upgrade nunca muda quem pode jogar (GDD §3.2) |
| `CosmeticData` | `data/cosmetics/` | `id: StringName`, `display_name: String`, `slot: StringName` (`&"hat"` \| `&"beard"`), `cost: int`, `unlock_hint: String`, `mesh_scene: PackedScene` |
| `EconomyData` | `data/economy/` | `quota_2_players`, `quota_3_players`, `quota_4_players`, `inspection_fee`, `rescue_cost`, `copy_worth_percent` (todos `PackedInt32Array`), `pure_edition: float`, `anomalous_fusion: float`, `max_page_charges: int`, `max_equipped_pages: int` (§4.4) |
| `RouteData` | `data/routes/` | `distance_m: float`, `climb_m: float`, `ring_count: int`, `ring_margin_m: float`, `ring_swing_m: float`, `ring_lift_m: float`, `ring_align_deg: float`, `ring_push: float`, `ring_push_s: float`, `debris_per_leg: int`, `debris_near_m: float`, `debris_far_m: float`, `debris_smallest: float`, `debris_largest: float`, `debris_turn_deg_s: float`, `chest_count: int`, `chest_aside_m: float`, `gust_count: int`, `gust_aside_m: float`, `gust_reach_m: float`, `gust_width_m: float`, `gust_push: float`, `gust_rest_s: float`, `gust_warn_s: float`, `gust_blow_s: float`, `raid_s: float` (§4.5) |
| `RouteModifierData` | `data/modifiers/` | `id: StringName`, `display_name: String`, `description: String`, `risk: int` (1 ou 2), `tier_min: int` (o ciclo a partir do qual ele aparece) (§7.11). Os efeitos, que no valor padrão não mudam nada: `loot_value_mult: float`, `loot_integrity_mult: float`, `extra_loot: int`, `pigeon_flock_bonus: int`, `extra_inspectors: int`, `extra_mannequins: int`, `blackout_enabled: bool`, `gust_strength_mult: float`, `edge_gusts: int`. `announcement: String` é o que a Rádio Fenda diz dele na saída (§7.16) |
| `NoiseData` | `data/noise/noise.tres` | `horn_m: float`, `bait_m: float`, `copying_m: float`, `sprint_m: float`, `sprint_from_mps: float`, `repeat_s: float` (§5.5) |
| `EnemyData` | `data/enemies/` | `per_night: int`, `spots: StringName`, `sight_m: float`, `sight_deg: float`, `patrol_mps: float`, `hurry_mps: float`, `patrol_m: float`, `idle_s: float`, `give_up_s: float`, `knocked_s: float`, `is_small: bool` (§7.15) |
| `SignalData` | `data/signals/` | `title: String`, `icon: Texture2D`, `marks_place: bool` (vale para o lugar que o jogador olha, e não para o mago), `pitch: float` (o som de aviso, mais grave ou mais agudo), `greets: bool` (faz a saudação) (§7.8) |

No `SpellData`, `cooldown` é o descanso de quem lançou, em segundos; `max_charges`, o teto de cargas do grupo por noite; `noise_radius`, o raio em metros do pulso que os inimigos ouvem (§5.5); e `scene_effect`, a cena do efeito (§7.9).

No `ItemData`, `base_value` são as moedas de um inteiro; `impact_damage_speed`, os m/s que ele aguenta; `noise_on_carry`, `noise_on_break` e `noise_on_use`, os raios em metros que os inimigos ouvem (§5.5); `is_scrap`, se é sucata ou destaque da noite, e `spawn_weight`, a chance dele entre os do mesmo tipo (§7.10); `is_metal`, o que o Ímã Caótico puxa (M3.5); `is_shiny`, o que o Pombo Mutante rouba (§7.15); e `mesh_scene`, uma `CollisionShape3D` com as malhas dentro, para a forma e o desenho andarem juntos, e um nó `Use` (`ItemUse`) nos que fazem algo.
No `CosmeticData`, `unlock_hint` é a conquista de um que não se compra, e `mesh_scene`, a peça desenhada em volta do osso dela, fica vazia só nas duas que já vêm no modelo do mago.
No `BroomData`, `drift_speed` (mãos soltas), `cruise_speed` (acelerador cheio) e `max_speed` (turbo) são o que o motor busca. A vassoura voa a 89 % disso, medido, porque o corpo dela tem amortecimento: por isso `cruise_speed` precisa passar de 5,9 para vencer quem anda a 5,2 m/s.
No `BroomData`, `wind_resistance` vai de 0 a 1 e é a parte da força das rajadas que a vassoura não sente (§4.5).

### 4.1 Vassoura (`broom.tscn`, M0.3) — sinais e API

`Broom` (`RigidBody3D`, grupo `broom`, layer 3, mask 1/2/3/4/6/7) com os marcadores `Seat1` a `Seat4` (`broom_seat.tscn`) e `CargoAnchor`, o escudo `BroomShield`, o guincho `Winch`, o `BroomCrane` e a `ArcaneHorn` (§4.2). Sinais: `crew_changed()` (alguém entrou, saiu ou trocou de lugar), `anchor_engaged()`, `anchor_released()`, `cargo_changed(total_cargo_kg: float)`, `landing_state_changed(state: LandingState)` (`AIRBORNE`/`APPROACH`/`READY_TO_ANCHOR`/`ANCHORED`), `turbo_state_changed(charge: float, active: bool, overheated: bool)` (emitido em degraus de carga/estado, não por tick), `impact_wobble(impact_speed: float)`. API: `is_anchored()`, `get_cargo_kg()`, `set_cargo(kg: float, lateral_m: float)` (peso lateral entorta para o lado pesado), `set_crew_count(count: int)` (cada mago soma `crew_member_mass_kg` à massa; **não** libera input — input é por assento ocupado), `break_anchor()` (eventos/inimigos quebram a âncora; nunca há botão de âncora: a vassoura ancora sozinha devagar e a até 0,9 m do chão ou, sem ninguém acordado a bordo, quando fica 1 s parada sobre qualquer coisa que não seja um mago), `get_total_mass_kg()`, `get_landing_state()`/`is_landing_ready()`/`get_anchor_progress()`/`get_ground_clearance_m()` (`-1` sem chão no raio), `get_turbo_charge()`/`is_turbo_active()`/`is_turbo_overheated()`/`is_wobbling()`, `get_propulsion_state()` (`&"anchored"`/`&"empty_sink"`/`&"braking"`/`&"turbo"`/`&"cruise"`/`&"drift"`), `get_throttle()` (de 0, na deriva, a 1), `apply_impact_wobble(impact_speed: float) -> bool`, `set_input_override(yaw, turbo, alt, brake, throttle)`/`clear_input_override()` (testes automatizados, mesma trava por assento), `claim_seat(occupant, preferred_index = -1)`/`release_seat(occupant)`/`swap_seats(a, b)`/`set_crew(occupants)`/`get_crew()`/`get_shield()`/`get_cargo()`/`get_winch()`/`get_crane()`/`get_horn()`/`get_seat_marker(i)`/`get_crew_count()`/`is_seat_occupied(index)`/`is_braking()`, `get_seat_count()`/`has_free_seat()`/`get_seat_definition(i)`/`set_group_size(1..4, voo)` (vazia, ou ancorada e com lugar para todos os que estão a bordo; com 1, o assento do Treino Livre vira, sobe, dá o turbo, freia e dispara o guincho, e a vassoura acelera sozinha sem chão a até 2,4 m; só a dupla fica com um voo que não seja o `CLASSIC`), `flight: BroomData.Flight` (§4.4). **A lista da tripulação é a verdade:** quem senta, sai ou troca muda o `BroomCrew`, e o `SeatController` de cada mago segue `crew_changed`. **Assentos como dado:** layouts de grupo 1/2/3/4 (`BroomSeatData`: papel/eixo/verbo/marker/offset; o eixo `yaw_altitude` é o de quem voa só, `yaw_throttle` o da frente na dupla e no trio, e `throttle` o do assento 2 no quarteto) vivem no `CrewSeats` que todos os modelos usam (`data/brooms/crew_seats.tres`, tabela GDD §3.2); `group_size` da vassoura escolhe o layout, os assentos que o grupo não usa ficam escondidos, e o `BroomCrew` agrega eixo/verbo pelo layout lendo o snapshot `seat_*` do ocupante. Campos de tuning do turbo/impacto vivem no `BroomData` (§4): `turbo_drain_per_s`, `turbo_regen_per_s` (dobro ancorada), `turbo_recover_charge` (histerese do superaquecimento), `turbo_yaw_factor`, `impact_wobble_speed`. Embarque (`scenes/player/seat_controller.gd`, executor; quem decide é o `InteractionArbiter` pelo snapshot): perto da vassoura ancorada ocupa o assento amarrado (`preferred_seat_index` = perfil local), fica preso ao assento por um `SeatAnchor` (`RemoteTransform3D` filho do assento) e ignora a layer do casco, desliga locomoção/mãos do mago (estado `SEATED`; A/D e Shift viram yaw/turbo) e a câmera, filha do mago, segue a vassoura; desembarque só com a vassoura ancorada. Segurando item não embarca (`board_denied(&"hands_full")`). Ordem por `process_physics_priority`: `PlayerInput` `−10` → `InteractionArbiter` `−5` → mago `0` → mãos `2` → assento `3` → arena/prompts `11`. Sinais do `SeatController`: `boarded(seat_index: int)`, `disembarked()`, `seat_changed(seat_index: int)` e `settled()` (começou a escorregar para outro assento; encaixou), `asked(act: Act)` (em rede, o pedido ao host, §7.3), `board_denied(reason: StringName)` (motivos de `get_board_block_reason()`: `&"already_seated"`/`&"hands_full"`/`&"no_anchored_broom_in_range"`/`&"seat_occupied"`), `disembark_denied(reason: StringName)` (`&"not_seated"`/`&"broom_not_anchored"`, ver `get_disembark_block_reason()`). **Integração M0:** o P2 a pé embarca pelo próprio Enter (`p2_interact`) no alcance, no Seat2 amarrado. Na cena integrada a vassoura nasce instanciada no `BroomSpawnPoint` da arena e o `WizardPlayerP2` usa `color_variant=1`. Massa total = casco + tripulação + carga. Só a carga reduz subida, aceleração e guinada (efeito de peso, GDD §3.2): quatro magos voam como dois.

### 4.2 Guincho, Modo Guindaste e Buzina Arcana (M1.4)

Três filhos da vassoura, simulados só no host; nos clientes eles mostram o que o `BroomSync` traz (§7.3).

| Nó | Sinais | O que faz |
| --- | --- | --- |
| `Winch` (`scenes/vehicles/winch.tscn`) | `fired()`, `caught()`, `let_go()`, `stowed()` | `use(eye, aim)` dispara o gancho a 26 m/s ou solta o que ele segura. `get_state()`: `STOWED`, `OUT`, `CAUGHT`, `BACK` |
| `BroomCrane` (nó de `broom.tscn`) | `locked()`, `freed()` | `toggle()` prende a vassoura no ponto onde ela pararia; `is_on()` |
| `ArcaneHorn` (`scenes/vehicles/arcane_horn.tscn`) | `blown()` | `blow()` soa, com `BroomData.horn_cooldown_s` de fôlego entre um toque e outro |

- **A corda é uma mola só, nunca uma cadeia de corpos:** `WinchSpring` puxa o nariz da vassoura e o alvo um contra o outro, nunca empurra, e recolhe a 3 m/s até 1,7 m. O desenho é um cilindro esticado do nariz ao gancho.
- **Alcance:** 14 m do nariz da vassoura, sem parede nem outra carga até o anel ou, com o anel dentro do chão ou da parede, até o meio do alvo: uma caixa caída sobre o próprio anel também engata. O gancho voa para o mesmo ponto que a mira achou livre (`WinchAim.way_to`). A carga que foge mais 4 m além disso escapa.
- **Mira:** `WinchAim.pick` serve ao marcador na tela do operador e à resposta do host, então o que acende é o que engata: o alvo mais perto do centro da câmera, até 20° dele, ou até 32° com o guincho magnético da Vassoura Turbinada (`BroomData.winch_aim_cos`). Sem alvo, o gancho voa para onde o jogador olha e volta.
- **Alvo fixo** (`StaticBody3D`): quem vem é a vassoura.
- **Mago** (`CharacterBody3D`): sem mola. A corda encurta 4 m/s e o traz; com uma quina entre o nariz e os pés dele, ele sobe reto até passar dela. O `HookPoint` é o paraquedas, a 3,4 m do pé. O resto é da §7.6.
- **Peso:** a parte da carga pendurada que a corda sustenta entra na conta do voo, como a do cesto. A vassoura a sustenta sem descer: o que a carga tira é subida, aceleração e guinada.
- **Modo Guindaste:** a vassoura fica no ponto e volta para ele depois de rajada ou puxão. A altitude move o ponto a 1,1 m/s, sem levá-lo mais de 0,9 m à frente da vassoura: um telhado no caminho não deixa nada para desfazer. A direção gira a vassoura, turbo e acelerador param. Ao travar, o nariz desliza para cima do alvo mais perto, até 3,5 m, que possa subir reto; o gancho então cai do nariz, sem mira. Batida e assento da direção vazio desligam o modo. Encostar no chão, não: a vassoura só ancora sozinha com o modo desligado, ou num pouso duro, mais rápido do que a descida do modo.
- **Câmera:** no Modo Guindaste ela descansa de lado e do alto (`ThirdPersonCamera.Mode.CRANE`), porque de trás os magos escondem a carga. O mouse e o stick continuam livres.

### 4.3 Valores e visual aprovados para o M2 (24/12/2026)

Decisões do tcortega sobre o que o GDD deixa em aberto.
Os números são hipótese até a telemetria do M3.11, que pode recalibrá-los.

- **Valor base das magias:** `SpellData.base_value` é 70 em todas, inclusive no Ímã Caótico do M3.5. Três cópias iguais rendem 70 × (100% + 60% + 40%) × 1,65 = 231, mais que as 210 de três magias diferentes, como o GDD §0.2 item 5 pede.
- **Equipamentos à venda:** nenhum no M2. A loja vende vassouras (M2.6, §7.10) e os cosméticos abaixo (M2.10, §7.11), que são dados em `data/cosmetics/`.
- **Terminais da Ilha-Base (M2.10, §7.10 e §7.11):** repartição pública da Guilda. Balcão de madeira, Mapa Estelar e cota em telas de tubo gordinhas com números legíveis de longe, balança e carimbo no balcão, espelho de pé com os chapéus ao lado.
- **Chapéus e barbas** (os do GDD §6.3): os cinco comprados somam 430 moedas.

| Cosmético | `slot` | `cost` | Como se consegue |
| --- | --- | --- | --- |
| Pontudo gigante | `&"hat"` | 0 | Já vem com o mago |
| Cone de trânsito | `&"hat"` | 60 | Compra |
| Chapéu de chef | `&"hat"` | 90 | Compra |
| Cartola | `&"hat"` | 150 | Compra |
| Balde furado | `&"hat"` | não se compra | Conquista: perder o Grimório na primeira noite |
| Clássica volumosa | `&"beard"` | 0 | Já vem com o mago |
| Bigode postiço enorme | `&"beard"` | 50 | Compra |
| Trançada curta | `&"beard"` | 80 | Compra |

### 4.4 Regras da economia (M2.1)

Os números vivem em `data/economy/economy.tres` e em `data/spells/`, e vêm do GDD §3.3 e §6.2 e da §4.3.
Nas listas por ciclo e por cópia, o último valor vale também para tudo o que vier depois.
O que o GDD não diz e o M2.1 decidiu:

- **Tamanho do grupo:** a cota segue quem está conectado até a partida para a primeira noite do ciclo, e depois não muda até o ciclo fechar. Quem está sozinho tem a cota de dois.
- **Fechamento do ciclo:** a Taxa de Vistoria sai antes da cota. O grupo passa quando o saldo cobre as duas, e o que sobra fica com ele.
- **Resgate:** paga o teleporte de quem caiu, nunca a queda: içado pelo guincho, ninguém paga (§7.6).
- **Resgate sem saldo:** nunca é recusado. O saldo fica negativo e a próxima venda paga a dívida.
- **Cópias:** cada cópia guarda o valor da ordem em que foi transcrita. Arrancar a primeira não promove a segunda.
- **Sinergia:** quando o livro forma os dois combos, vale o maior. A soma é arredondada para a moeda mais próxima.
- **Página repetida com 2 cargas:** a carga não passa de 2, então arrancá-la de novo só custa. A tela da página avisa (§7.10).
- **Cota não paga:** saldo, ciclo e noite voltam ao começo, e a vassoura volta a ser a de aprendiz (M2.2). As páginas arrancadas ficam, porque o GDD §3.3 as chama de desbloqueio permanente, e os cosméticos também (GDD §2.1).
- **Dano (M2.6):** cada m/s acima do que o item aguenta tira 10% da integridade. Uma queda de 1,6 m custa uns 11%.
- **Vassoura nova (M2.6):** paga o preço cheio, sem nada de volta pela antiga, e nunca é pior do que a que o grupo já tem. A cota não reserva moedas: a segunda pergunta da compra diz quanto sobra e quanto a cota pede.
- **Página arrancada (M2.6):** já vai equipada na noite seguinte, se couber nas duas. Quem tem mais de duas troca as equipadas no guichê 1, antes de sair (§7.10).

---

### 4.4 Voos da dupla (protótipo do M2.0a)

Uma dupla escolhe entre três voos na mesma build, por `BroomData.Flight`.
É protótipo: só a decisão do M2.0b torna um deles contrato, e o `CLASSIC` continua selecionável até o M2.14.

| Voo (nome na placa) | Assento da frente | Assento de trás |
| --- | --- | --- |
| `CLASSIC` (Voo 1) | tabela do GDD §3.2 | tabela do GDD §3.2 |
| `DIAGONAL` (Voo 2) | eixo `nw_se`: W ou A sobe à esquerda, S ou D desce à direita; buzina | eixo `ne_sw`: W ou D sobe à direita, S ou A desce à esquerda; guincho |
| `SPLIT` (Voo 3, variante B) | eixo `up_left`: W sobe, A vira à esquerda; buzina | eixo `down_right`: S desce, D vira à direita; guincho |

- **Soma (`BroomPulls`):** cada assento puxa nos sentidos do eixo dele (`BroomPulls.WAYS`), e a soma entra no voo de sempre como guinada e altitude. Uma diagonal sozinha dá metade de cada lado; duas dão um sentido reto inteiro. A base de movimento (`BroomFlight`) é a mesma nos três.
- **Mão:** zona morta de 0,25 e rampa de 0,15 s até o puxão cheio.
- **Segurar:** puxões que se anulam param a vassoura no ar, com um balanço de até 0,07 rad. Nas diagonais, dois eixos perpendiculares nunca se anulam: quem segura é uma mão atravessada no próprio eixo (W+D na frente, W+A atrás). No `SPLIT` é sobe contra desce, ou esquerda contra direita.
- **Ninguém puxando:** a vassoura segue devagar e desce a 0,35 m/s, até ancorar sozinha.
- **Shift:** W e S aqui puxam, então o acelerador é o Shift. Um só, qualquer dos dois, voa a `cruise_speed` sem gastar turbo; os dois juntos, num sentido reto ou reto para a frente, dão o turbo.
- **Sem freio e sem Modo Guindaste** no `DIAGONAL` e no `SPLIT`: segurar é o freio.
- **Trocar:** `broom_flight_mode`, de qualquer um dos dois, com a vassoura ancorada. Quem decide é o host (`Act.FLIGHT`, §7.3). Com três ou quatro na sala, o voo volta ao `CLASSIC`.
- **Setas (`PullArrows`):** uma por sentido de cada assento, âmbar na frente e verde-água atrás, maiores conforme o puxão. A bola mostra a soma e fica dourada quando os dois puxam no mesmo rumo. Ficam por cima da palha, que esconderia a de baixo.

### 4.5 Rota da noite (M2.3) e travessia (M2.11)

`RouteData` diz onde fica a ilha e o que há no caminho.
A primeira é `data/routes/parking_lot.tres`.

- **Travessia de 45 a 60 s (GDD §2.2):** da decolagem à âncora, com turbo sempre que ele deixa. Com a vassoura de hoje são 330 m em 47 s, medidos por `tests/expedition_check.gd`, que reprova fora da faixa. Outro jeito de voar pede outra `distance_m`, e nada mais muda.
- **Sem turbo**, só no acelerador, a volta leva 58 s, medidos pelo mesmo teste e na mesma faixa. Sem ninguém no acelerador não há travessia: a vassoura deriva a 1,3 m/s.
- **Lugares:** o pouso da ilha fica em `(0, climb_m, -distance_m)` a partir do pouso da base. Os anéis vão de `ring_margin_m` depois de um até `ring_margin_m` antes do outro, `ring_lift_m` acima da reta e balançando `ring_swing_m` para os lados. Tudo sai do dado, igual em todos os computadores.
- **`raid_s`:** da primeira aterrissagem na ilha até a Tempestade Arcana chegar.

O nó `Crossing` (`scenes/world/crossing.gd`), em `online_world.tscn`, põe o que há entre os anéis.
O `CrossingLayout` sorteia os lugares da seed da noite (§7.12), então todo computador mostra a mesma travessia sem RPC novo.
Um trecho é o caminho de um anel ao seguinte, e a linha reta entre os dois está sempre livre de destroços.
Distâncias, forças e tempos ficam todos no `RouteData`.

| O que há | Como se vê | O que faz |
| --- | --- | --- |
| Anel (`Route`, `ring_*`) | Aceso, e um vento atrás da vassoura quando empurra | Quem o cruza a até `ring_align_deg` da reta, na ida ou na volta, ganha `ring_push` m/s² por `ring_push_s`. Torto, só acende o próximo |
| Destroços (`DebrisField`, `debris_*`) | `debris_per_leg` por trecho, girando devagar | São sólidos: batida balança a vassoura e, mais rápida, custa chapéu e barba (`BroomImpact`, §4.1) |
| Rajada (`Gust`, `gust_*`) | Uma nuvem de cara emburrada ao lado do trecho. Por `gust_warn_s` ela incha com a legenda "Rajada chegando" e os primeiros riscos mostram por onde o vento vai | Sopra atravessado por `gust_blow_s` e descansa `gust_rest_s`. A força é `gust_push × strength × (1 − wind_resistance)`, em m/s². `strength` é 1, menos na Ventania (§7.11) |
| Baú de balão (`SkyChests`, `chest_*`) | Um baú pendurado de um balão | O guincho o solta, e o balão estoura. Daí em diante é loot como outro qualquer (§7.10). Se cair no caminho, volta a pender de um balão |

- **Controles nunca mudam:** só o host empurra, sempre por fora (`apply_central_force`), e nada vira a vassoura nem troca o que uma tecla faz. A força é por massa, então o empurrão é o mesmo com dois, três ou quatro a bordo. Ancorada, a vassoura não sente nada.
- **O mesmo relógio:** as rajadas e os destroços usam a hora do `TrapSync` (`beat_s`, §7.13).
- **Pelo menos um baú fica fora do vento**, para quem quiser pescar com calma.
- **`Gust` serve fora da travessia:** quem tem uma diz a hora (`run`) e pergunta o vento de um lugar (`wind_at`). É a mesma que a Ventania põe nas bordas da ilha (§7.11), e é dela que o M2.18 parte.
- **`Gust.strength`:** multiplica a força, e a nuvem cresce e os riscos correm junto, para quem olha saber antes que ela sopra mais.

`tests/crossing_check.gd` joga a travessia com dois jogos no mesmo PC e um terceiro que entra depois, `tests/crossing_layout_tests.gd` confere os sorteios de 300 noites, e `tests/local_training_check.gd` pesca um baú no treino, com um e com dois jogadores.

---

## 5. Autoloads e Sinais Canônicos

> **Atenção:** Nenhum autoload deve ser registrado em `project.godot` (`[autoload]`) antes que o respectivo script exista e esteja validado no CI.

| Singleton | Caminho | Responsabilidade | Sinais canônicos previstos |
| --- | --- | --- | --- |
| `GameManager` | `res://autoload/game_manager.gd` | Estado da partida, ciclo de 3 noites, cota e timer da Tempestade Arcana | `phase_changed(new_phase: StringName)`, `night_started(cycle: int, night: int)`, `storm_timer_updated(seconds_left: float)`, `storm_expired()` (os dois saem em todos os computadores, §5.3) |
| `NetworkManager` | `res://autoload/network_manager.gd` | ENet (LAN dev) / Steam P2P (externo), lobby host/join, RPCs e seed | `peer_connected_game(peer_id: int)`, `peer_disconnected_game(peer_id: int)`, `seed_synced(world_seed: int)`, `connection_state_changed(state: StringName)`, `match_started()` |
| `EconomyManager` | `res://autoload/economy_manager.gd` | Sinergias do Grimório, página arrancada (teto 2 equipadas), saldo e upgrades | `balance_changed(new_balance: int)`, `quota_updated(paid: int, target: int)`, `torn_page_saved(spell_id: StringName)`, `cycle_quota_result(success: bool)`, `progress_changed()` |
| `NoiseSystem` | `res://autoload/noise_system.gd` | Pulsos de ruído com raio por fonte (buzina 25m, quebra 15m, registradora 12m, torradeira/transcrição 10m, corrida 6m), só no host (§5.5) | `noise_emitted(origin: Vector3, radius: float, source_tag: StringName)` |
| `AudioManager` | `res://autoload/audio_manager.gd` | Todo som do jogo: pool de SFX 3D, sons de tela, ambiência e música; troca de ambiência por módulo quando houver módulos | `sfx_played(sfx_id: StringName)`, `caption_heard(caption: String, at: Vector3)`, `ambience_changed(zone_id: StringName)`, que sai a cada `set_zone(zone_id)`. A `cold_storage` cala a música (M3.3) |
| `Voice` | `res://scenes/voice/proximity_voice.tscn` | Voz dos jogadores da sala, do lobby ao fim da partida (§7.4); registrado no M2.21 | `voice_added(voice: WizardVoice)` |
| `SaveManager` | `res://autoload/save_manager.gd` | Progresso do grupo entre uma abertura do jogo e a outra (§5.4 e §8); só o host escreve | `save_loaded(version: int)`, `save_written()`, `save_recovered(from_backup: bool)` |

O CI confere cada script sozinho, sem os autoloads, então os nomes deles não existem ali.
Pegue o nó com `get_node(^"/root/NetworkManager")`, tipado pela classe: `NetworkManagerNode`, `AudioManagerNode`, `GameManagerNode`, `EconomyManagerNode`, `SaveManagerNode`, `NoiseSystemNode`.

### 5.1 `NetworkManager` (M1.1)

| Membro | Contrato |
| --- | --- |
| `create_room()`, `join_room(address: String)`, `leave_room()` | Entrar e sair de uma sala. O resultado chega pelos sinais. `address` é o IP no ENet e o SteamID64 do host na Steam |
| `transport: NetworkTransport` | Steam quando ela está aberta e conectada, ENet quando não está. `-- --lan` na linha de comando força o ENet; quem define `transport` antes do `_ready` escolhe no lugar dele. As telas só perguntam `uses_invites()` |
| `state: StringName` | `&"offline"`, `&"connecting"`, `&"hosting"`, `&"connected"` (constantes na classe) |
| `last_error: StringName` | Por que a sala acabou ou não abriu: `&"cannot_host"`, `&"bad_address"`, `&"unreachable"`, `&"room_full"`, `&"wrong_version"`, `&"host_left"` (o host fechou a sala), `&"connection_lost"` (o host sumiu sem se despedir), `&"network_lost"` (só no host: o computador dele ficou sem rede); vazio quando o jogador saiu por vontade própria |
| `lost_room: String` | Endereço da sala de onde este jogador caiu, até entrar numa sala de novo. O menu mostra "Voltar para a sala" enquanto não está vazio |
| `world_seed: int` | Sorteada pelo host ao abrir a sala, igual em todos; 0 fora de sala. Dela sai a ilha de cada noite (§7.12) |
| `peer_at(slot: int)`, `slot_of(peer_id: int)` | Lugar de 0 a 3, com o host sempre no 0. O lugar decide a cor do mago (`WizardPalette`); quem entra ocupa o primeiro livre. Quem cai durante a partida continua dono do lugar, que fica com `peer_at` 0, e volta para ele com outro `peer_id` (M1.7). No lobby o lugar fica livre na hora |
| `person_of(peer_id: int)`, `has_person(person: String)` | A identidade estável de quem está na sala (§7) e se ela tem um lugar aqui, mesmo ausente |
| `door: RoomDoor` | Confere versão e identidade antes de alguém entrar (§7). `version` é a deste jogo; `host_version`, a da sala que recusou |
| `start_match()`, `playing: bool`, `match_started()` | O host chama `start_match()` quando a arena dele já carregou; os outros ouvem `match_started` e vão atrás. `playing` volta a `false` ao sair da sala (M1.2) |
| `free_kept_slots()` | Só no host: quem caiu e não voltou perde o lugar. O `GameManager` chama no fim da noite (M2.1) |

- **Ordem dos sinais ao entrar:** `connection_state_changed`, `seed_synced`, `peer_connected_game` e, se a partida já começou, `match_started`. `peer_connected_game` sai uma vez por jogador na sala, inclusive o próprio. Quem volta tão rápido que o host ainda não tinha visto a queda aparece como `peer_disconnected_game` do `peer_id` antigo e `peer_connected_game` do novo.
- **Ordem ao sair ou cair:** `peer_disconnected_game` de cada um, depois `connection_state_changed(&"offline")`, com `last_error` já preenchido.
- **Erro inofensivo ao sair de uma sala:** no jogo exportado para Linux, o registro ganha um `Attempt to disconnect a nonexistent connection from '…'. Signal: 'tree_exited', callable: ''.` para cada nó que trocou RPC, como `NetworkManager`, `WizardCrew`, `BroomSync`, `CrateSync` e `Voice`. Vale para o host e para o convidado, do lobby ou da partida. Quem entra numa segunda sala vê também `Signal 'tree_exited' is already connected to given callable '' in that object.`. É um defeito do Godot 4.7.2: nas builds de release, o cache de RPC não reconhece a ligação que ele mesmo fez ([PR #123998](https://github.com/godotengine/godot/pull/123998), corrigido no 4.8). O cache é esvaziado do mesmo jeito, e o que sobra é uma ligação por autoload, que não aumenta: depois da segunda sala, a contagem de objetos e de nós foi a mesma da primeira. No Windows não apareceu em nenhuma de 16 saídas de convidado. Só estas duas mensagens, com `tree_exited` e `callable` vazio, podem ser ignoradas.
- **Convite aceito (M1.6):** `transport.invite_accepted` chama `join_room` de qualquer lugar do jogo, sem passar por tela nenhuma. Quem estiver numa cena de jogo sai dela: o nó `InviteExit` da `arena_base.tscn` volta ao menu quando o estado vira `&"connecting"`, ou já está assim quando a cena abre, e o menu mostra a busca. Numa partida em rede a sala acaba antes, e quem volta ao menu é o `WizardCrew`; o `InviteExit` então não faz nada, para o menu não abrir duas vezes. Cena de partida que não herde da `arena_base.tscn` precisa do mesmo nó, e uma transição que leve a outra cena para quando o convite chega (`_show_search` no menu).
- **Troca de cena:** nunca chame `change_scene_to_*` de um tween ou de um `create_timer`, nem com `call_deferred`. O Godot põe a cena nova na árvore antes de rodar os tweens e timers do quadro, então a troca só acontece no quadro seguinte, e o que fica na tela enquanto a arena carrega é um quadro sem cena, todo cinza. O `Curtain` do menu espera o próximo `process_frame`.

### 5.2 `AudioManager` (M2.8)

Registrado no `project.godot`.
É o único caminho de som do jogo, com exceção da voz (§7.4): nenhuma cena cria player, bus ou música próprios.
Pegue o nó com `get_node(^"/root/AudioManager")`, tipado por `AudioManagerNode` (§5).

| Membro | Contrato |
| --- | --- |
| `play_at(sfx_id, at, intensity = 1.0, pitch = 1.0) -> bool` | Toca no mundo, no bus `SFX`. `intensity` vai de 0,2 a 1,6. `false` se o banco não tem o som |
| `play_ui(sfx_id, intensity = 1.0, pitch = 1.0) -> bool` | Toca só para quem está neste computador, no bus `UI` |
| `player_on(sfx_id, owner) -> AudioStreamPlayer3D` | Um player próprio, filho de `owner`, para som que acompanha algo ou pode ser cortado no meio (o turbo e a transcrição de 3 s). Quem pediu toca e para |
| `announce(sfx_id, words)` | Toca como `play_ui` e emite `caption_heard` com `words`: um aviso que todos ouvem, estejam onde estiverem (§7.16) |
| `music_on(owner, reach_m) -> AudioStreamPlayer3D` | A música do jogo saindo de algo do mundo, no bus `Music`, ouvida só a até `reach_m`. Quem pediu toca e para |
| `set_excitement(value)` | De 0 a 1: a música sobe com o voo |
| `set_zone(zone_id)` | Onde está quem joga. Nas de `SILENT_ZONES`, hoje só a `cold_storage`, a música some em 1,5 s e fica a ambiência. Vazio é o resto do jogo |
| `ambience_changed(zone_id)` | Sai a cada `set_zone` |
| `sfx_played(sfx_id)` | Sai a cada som tocado por `play_at` e `play_ui` |
| `caption_heard(caption, at)` | Sai quando `play_at` toca um som cuja receita tem `caption`, e a cada `announce`, com `at` em `Vector3.INF`: um som que vem de toda parte. A `CaptionList` escreve no canto da tela (§7.8) |

- **Os sons são receitas:** `data/audio/sfx_bank.tres`, sintetizadas uma vez quando o jogo abre. Som novo é uma receita nova ali, sem código.
- **Legenda (M2.13):** é o campo `caption` da receita, em português e curto. Só tem legenda o que o jogador precisa saber: hoje "Tombo", "Buzina", "Carga caiu", "Algo quebrou", "Buzina de caminhão", "Torradeira", "Gerador ligado", "Mina de mola", "Placa de peso", "Porta fechando", "Gangorra", "Rajada chegando", "Pombo mergulhando", "Pombo roubou algo", "Apito do Fiscal", "Carimbo de apreensão", "Passo de manequim", "Manequim agarrou alguém" e "Sombra de Fenda". Som novo ganha a dele preenchendo o campo, sem código.
- **Quem ouve a arena:** o `AudioDirector` de cada arena liga os sinais do jogo aos sons e não toca nada sozinho. Som nunca trafega na rede: cada computador toca o que vê acontecer.
- **Sem corte e sem *clipping*:** são 32 vozes, e o `Master` tem um limitador em −1 dBFS. O `audio_sfx_check.gd` confere os dois com os 17 sons de quatro magos arremessados de uma vez, ouvidos a 1 m.
- **Fechar o jogo:** a janela e o botão "Sair" passam pelo mesmo lugar, a notificação `NOTIFICATION_WM_CLOSE_REQUEST`. O `AudioManager` pausa o jogo, para todos os sons, espera o Godot soltar cada um (até 0,1 s nas medidas, 0,5 s no máximo) e só então chama `quit()`. Quem criar outro jeito de fechar propaga essa notificação a partir da raiz e nunca chama `quit()` direto: no Godot 4.7.2, som que ainda toca no fim fica para trás com o aviso `ObjectDB instances were leaked at exit`, e a voz de um amigo fica nas mãos do motor depois de o two-voip já ter saído da memória. A correção sai no 4.9 ([PR #122742](https://github.com/godotengine/godot/pull/122742)). Quem guarda o playback de um player, como a voz (§7.4), solta-o nessa mesma notificação. O `tests/close_check.gd` confere os dois jeitos em jogos de verdade.

### 5.3 `GameManager` e `EconomyManager` (M2.1)

Só o host decide com os dois.
Nos clientes eles repetem o que o host conta: o relógio da tempestade, a noite, o saldo, a cota, a vassoura, as páginas e os cosméticos do grupo.
É deles que o Contrato (§7.7) e as telas que vierem leem, em qualquer computador.
Quem chama já conferiu quem pediu e a distância (§7).
Os dois são irmãos do `NetworkManager` e o acham pelo caminho `../`, porque os testes rodam vários jogos num processo só.

| Membro do `GameManager` | Contrato |
| --- | --- |
| `cycle`, `night`, `phase` | Ciclo a partir de 1, noite de 1 a 3, e `&"preparation"` (na Ilha-Base, antes de sair), `&"expedition"` (da saída até pousar de volta) ou `&"settlement"` (apuração) |
| `nights` | Quantas noites a partida já começou. Ao contrário de `night`, nunca volta atrás, nem quando o grupo perde o ciclo. Com a seed, decide a ilha (§7.12) |
| `daily` | O dia UTC, contado desde 1970, da Expedição Diária que o grupo escolheu; 0 na ilha do próprio grupo. Volta a 0 a cada noite nova |
| `visit(day)` | Troca a ilha da mesma noite: a da Expedição Diária daquele dia ou, com 0, de novo a do grupo. Só na preparação. Livro, magias, rotas e `nights` ficam como estão |
| `island_changed` | Só no host: há outra ilha para preencher, em toda noite nova e a cada `visit`, e no host ela já está de pé. Um convidado pode ainda não ter a dele. Quem põe peças, carrinhos e inimigos escuta este sinal |
| `count_players()` | Quantos estão ligados à sala, até quem ainda carrega a partida. Decide a cota na primeira noite e é o que o registro da renda anota (§8.1) |
| `depart()`, `come_home()`, `end_night()` | Um passo da noite cada um, nessa ordem. Fora da vez devolvem `false` e nada muda |
| `start_night(cycle, night)` | Põe o grupo em casa, antes daquela noite. É por aqui que o save (M2.2) retoma |
| `call_storm(seconds)` | Começa o relógio da raid. Só na expedição e uma vez por noite: pousar na ilha de novo devolve `false` e não dá mais tempo |
| `tell_storm(guest)` | Conta o relógio a quem entrou no meio da raid |
| `stamps`, `stamps_given()` | Os carimbos da última noite vendida, dois números para cada `NightStamps.Award`: o lugar de quem ganhou (-1 = ninguém) e quanto. Vazio antes da primeira venda. Quem os traz é a `NightSale` (§7.10), e quem os mostra é o verso do Contrato (§7.7) |

| RPC (`GameManager`) | Direção e modo | Parâmetros | Quando | Validação |
| --- | --- | --- | --- | --- |
| `share_storm` | host→todos, o host inclusive, `reliable` | `seconds_left: int` | Uma vez por segundo com a tempestade a caminho | Só o host pode chamar. Vira `storm_timer_updated` em cada computador, e em 0 também `storm_expired`, uma vez |
| `share_goods` | host→quem já está na sala, `reliable` | `pages: Dictionary[StringName, int]`, `equipped: Array[StringName]`, `cosmetics: Array[StringName]` (os comprados ou conquistados) | Logo antes de cada `share_night` | Só o host pode chamar. O cliente passa a ter os mesmos valores e emite `progress_changed`. O save do cliente não muda (§5.4) |
| `share_night` | host→quem já está na sala, `reliable` | `new_cycle: int`, `new_night: int`, `new_nights: int`, `new_daily: int`, `new_phase: StringName`, `balance: int`, `quota: int`, `broom_id: StringName` | A cada mudança de fase, de cota ou do que o grupo tem, e quando alguém entra na sala, no meio da noite inclusive | Só o host pode chamar. O cliente passa a ter os mesmos valores e emite os mesmos `phase_changed` e `quota_updated`; o primeiro sai também quando muda só `nights`, para quem entra, ou só `daily`. `night_started` continua só do host. O save do cliente não muda (§5.4) |

- **Quem chama:** a `Expedition` (§12.1), quando a vassoura sai da base, pousa na ilha e volta. Quem chama `end_night()` é a `NightSale` (§7.10), quando o grupo fecha a venda.
- **Fim do relógio:** mudar de fase, recomeçar a noite ou sair da sala o apaga. No 0, o `NightEnemies` do host solta a Sombra de Fenda (§7.15).

- **`end_night()`** solta o lugar de quem não voltou e abre a próxima noite. Depois da terceira, fecha o ciclo: cota paga abre o ciclo seguinte, cota não paga volta ao ciclo 1, noite 1.
- **`match_started`** recomeça a noite em que o grupo estava: uma partida pode ter acabado no meio dela.

| Membro do `EconomyManager` | Contrato |
| --- | --- |
| `balance`, `quota`, `quota_covered()`, `inspection_fee()`, `rescue_cost()` | Saldo e preços do ciclo. `quota_covered()` é o `paid` de `quota_updated`: quanto da cota o saldo cobre, já separada a taxa |
| `sale_value(book, torn = -1)`, `tear_cost(book, torn)` | Quanto o livro rende, e quanto a venda perde se o grupo guardar a página daquela posição |
| `page_values(book)`, `synergy_of(book)` | As duas partes da conta, para a Balança mostrar |
| `sell_book(book, torn = -1)`, `sell_loot(coins)`, `pay_rescue()` | Mexem no saldo; a venda do livro também guarda a página arrancada |
| `pages`, `equipped`, `equip_page(id)`, `equip_next_pages()` | Cargas por noite de cada página guardada, e as que vão na próxima noite. `equip_next_pages()` passa para a escolha seguinte, com todas as que cabem, e percorre todas |
| `broom_id` | A vassoura do grupo, pelo `id` do `BroomData`. Começa em `&"apprentice_broom"` |
| `BROOMS`, `broom()`, `buy_broom(model)` | Os quatro modelos do GDD §3.2, do pior ao melhor; o que o grupo tem; e a compra, que devolve `false` sem moedas ou quando o modelo não é melhor |
| `cosmetics_unlocked`, `unlock_cosmetic(id)`, `has_cosmetic(peça)`, `buy_cosmetic(peça)` | Chapéus e barbas comprados ou conquistados. Os que já vêm com o mago (§4.3) não aparecem na lista, mas `has_cosmetic` os conta. A compra devolve `false` sem moedas, para o que o grupo já tem e para o que é conquista |
| `cosmetics_equipped`, `equip_cosmetic(slot, id)` | O que o mago do host usa em `&"hat"` e `&"beard"`; o que os outros usam está no `Wardrobe` (§7.11). Um `id` vazio tira a peça, e `slot` que não está ali usa o que vem com o mago |
| `looks_of_guests`, `keep_look(person, look)` | Só no host: o mesmo de cada convidado, pela identidade estável dele (§7). Vai para o save (§8). Quem volta a usar só o que veio com o mago sai da lista |
| `progress_changed()` | Algo que o save guarda mudou. Quem criar um campo novo do save emite este sinal ao mudá-lo |

`book` é um `Array[SpellData]` na ordem em que o grupo transcreveu.

### 5.4 `SaveManager` (M2.2)

Ninguém precisa chamar nada: ele carrega quando o jogo abre e salva quando algo muda.
É irmão dos outros managers e os acha pelo caminho `../`, como na §5.3.
O formato e a troca dos arquivos ficam em `SaveFile` (`autoload/save_file.gd`), e as regras do arquivo na §8.

| Membro | Contrato |
| --- | --- |
| `path: String` | O arquivo. Quem o define antes do `_ready` escolhe outro, como fazem os testes |
| `save_loaded(version)` | Um save foi lido, do arquivo ou do backup |
| `save_written()` | O arquivo no disco tem o progresso de agora |
| `save_recovered(from_backup)` | O arquivo não pôde ser lido: `true` se o backup foi aberto, `false` se o grupo começou do zero |

- **Quando salva:** no fim do quadro em que `progress_changed` ou `night_started` saiu, e ao fechar o jogo. No fim do quadro porque o ciclo fecha em dois passos, e um arquivo do meio deles perderia as moedas e o ciclo que elas pagaram. Abrir o jogo não grava nada.
- **Quando lê:** ao abrir o jogo, ao sair da sala de outra pessoa e ao abrir uma sala, porque outra cópia do jogo no mesmo PC pode ter jogado. Se o arquivo estragou com o jogo aberto, vale o que o jogo já tinha.
- **Convidado:** entre `&"connected"` e a saída nada é gravado, embora os managers dele tenham os valores do host (`share_goods` e `share_night`, §5.3). Ao sair, o progresso dele volta do arquivo.
- **Disco recusou:** o jogo segue, o log registra o erro e uma nova tentativa sai a cada 2 s.
- **Testes e demos:** com um script de `SceneTree` no lugar do jogo, o autoload fica parado, para não mexer no save de quem roda os testes. Quem testa o save põe um `SaveManagerNode` com `path` próprio (`tests/save_check.gd`).

### 5.5 `NoiseSystem` (M3.6)

Quem faz barulho chama `emit_noise(origin, radius, source_tag)`, e todo `noise_listeners` dentro do raio ouve na mesma hora.
Só o host tem ouvintes: no computador de um convidado a chamada não faz nada.

| Membro | Contrato |
| --- | --- |
| `emit_noise(origin: Vector3, radius: float, source_tag: StringName)` | Raio 0 é silêncio |
| `noise_emitted(origin, radius, source_tag)` | Sai a cada ruído, mesmo sem ninguém por perto |
| `hear_noise(origin: Vector3, loudness: float, source_tag: StringName)` | O que todo ouvinte tem. `loudness` cai em linha reta, de 1 na fonte a 0 no raio, e do raio em diante ninguém ouve |

| Ruído | Raio | `source_tag` | De onde vem o número |
| --- | --- | --- | --- |
| Buzina Arcana | 25 m | `&"horn"` | `NoiseData.horn_m` |
| Isca, a cada grito | 15 m | `&"bait"` | `NoiseData.bait_m` |
| Cópia no altar, a cada 0,5 s | 10 m | `&"copying"` | `NoiseData.copying_m` |
| Mago correndo no chão, a cada 0,5 s | 6 m | `&"sprint"` | `NoiseData.sprint_m`, acima de `sprint_from_mps` |
| Item que quebra, é usado ou bate a gaveta | §7.10 | o `id` do item | `ItemData` |
| Magia lançada | §7.9 | o `id` da magia | `SpellData.noise_radius` |

- **A Isca não tem raio no GDD:** os 15 m são hipótese, os mesmos de algo que quebra.
- **Correr é pela velocidade:** o `SprintNoise` (`scenes/player/sprint_noise.gd`) olha no host quem passa de 6,7 m/s com os pés no chão, sem mensagem nova.
  Andar depressa não chega lá, e correr com um item leve na mão passa.
- **Parede não abafa** o som.

`tests/noise_check.gd` mede o alcance, a queda com a distância e as fontes, menos as magias, que estão no `tests/enemy_sync_check.gd`.

---

## 6. Protocolo de Testes Automatizados (CI)

Toda suíte é um script que estende `SceneTree` e entra na lista de `tests/run_suites.sh`, o único lugar que as lista, com a linha que ela só imprime quando termina verde. Lógica pura entra em `res://tests/run_tests.gd`. O workflow `.github/workflows/ci.yml` divide a lista entre máquinas que rodam ao mesmo tempo. Com o projeto já importado, para rodar todas, uma parte (a primeira de quatro) ou uma só:

```bash
GODOT=<godot> tests/run_suites.sh
GODOT=<godot> tests/run_suites.sh 0 4
godot --headless --path . --script res://tests/run_tests.gd
```

O script deve encerrar com `quit(0)` em sucesso ou `quit(1)` em qualquer falha de asserção.

Gates de playtest e critérios nota-10 **não** vivem aqui: a fonte única de limiares, amostras e ações de no-go é `docs/PROGRESS.md` §"Gates mensuráveis" e §"Critérios nota-10 por ponto". Este documento guarda só os contratos técnicos que os gates medem.

---

## 7. Rede, Autoridade e RPCs

Modelo: **host-autoridade** (GDD §8), 2–4 jogadores, sem servidor dedicado, sem host migration no MVP. Um host sozinho abre a mesma partida para o Treino Livre (§12.1).

| Entidade | Autoridade | Clientes |
| --- | --- | --- |
| Vassoura, guincho, Grimório, Contrato, loot, acessórios soltos | Host simula física | Interpolam transform; enviam só input/intenção |
| Mago do próprio jogador | Cliente prediz locomoção; host valida posição final | Interpolam os outros magos |
| Inimigos, armadilhas (§7.13), placas e gangorra (§7.14), Sombra de Fenda, timer da noite | Host | Interpolam / exibem |
| Economia, cota, apuração, upgrades | Host decide; resultado replicado | Exibem; nunca calculam saldo localmente |
| Seed da ilha, modificador de rota | Host sorteia e envia o inteiro | Geram localmente (determinístico, BFS, §7.12) |

Regras de RPC:

- Cliente **nunca** chama RPC que altere estado do mundo diretamente: envia intenção (`request_*`, ex.: `request_hands`, `request_act`, `request_cast(spell, aim)`) e o host valida distância, posse, cooldown e fase da noite antes de executar e replicar o resultado (`*_applied` / sincronização de propriedade).
- Todo RPC novo entra nesta seção no mesmo PR: nome, direção (cliente→host ou host→todos), parâmetros tipados e validação do host.
- RPCs do `NetworkManager` (só o host pode chamar; confiáveis, menos a `close_room`); as dos magos estão na §7.2, as da vassoura na §7.3, as da voz na §7.4, as das caixas na §7.5, as da queda na §7.6, as do Grimório na §7.7, as das magias na §7.9, as da venda e da oficina na §7.10, as da rota e do espelho na §7.11, as das armadilhas na §7.13, as das placas e da gangorra na §7.14 e as da noite e da tempestade na §5.3:

  | RPC | Direção | Parâmetros | Quando |
  | --- | --- | --- | --- |
  | `sync_room` | host→cliente | `new_seed: int`, `peers: PackedInt32Array` (`peer_id` em cada um dos 4 lugares, 0 = ninguém conectado ali), `people: PackedStringArray` (identidade estável do dono de cada lugar, vazia = livre), `starts: bool` (a partida começou) | A cada entrada, saída ou volta, quando a partida começa e quando uma noite acaba, para todos os clientes |
  | `refuse_join` | host→cliente | `reason: StringName` (um dos `last_error`) | Sala cheia, logo antes de o host desligar aquele cliente |
  | `close_room` | host→cliente, `unreliable_ordered` | nenhum | O host fecha a sala ou o jogo (§7.1) |

- Input de voo/assento trafega como estado contínuo amostrado (não como evento por tecla), com o turbo e o freio, que são segurados; os outros verbos (guincho, escudo, isca, buzina) e a troca de assento trafegam como intenção discreta.
- Transporte atrás de interface única no `NetworkManager`: ENet (dev LAN) e Steam P2P/relay (externo, obrigatório antes de playtest externo). Código de gameplay nunca referencia o transporte diretamente. A interface é `autoload/network_transport.gd` (`NetworkTransport`); a do ENet é `autoload/enet_transport.gd`, porta UDP 7777. A da Steam é `autoload/steam_transport.gd` (M1.6).
- **Decisões do spike M1.0 (24/12/2026):** transporte Steam pelo GodotSteam, voz pelo two-voip e interpolação manual da vassoura, sem netfox. Motivos, versões e licenças em `docs/DEPENDENCIES.md`; protótipo descartável em `tools/m1_0_spike/`; contratos e números na §7.1. O M1.3, o M1.5 e o M1.6 integram a decisão, não a descobrem.
- **Identidade estável (M1.7):** `peer_id` muda a cada conexão e não identifica ninguém. Quem é cada um vem de `NetworkManager.person_of(peer_id)`, igual em todas as sessões:

  | Transporte | Identidade | De onde vem |
  | --- | --- | --- |
  | Steam | SteamID64 em decimal, 17 algarismos | Da própria conexão da Steam |
  | ENet | SHA-256 da credencial, 64 caracteres hexadecimais | A credencial é o SHA-256, também em hexadecimal, de `"<chave> <número>"` (`LocalIdentity`). A chave são 32 bytes sorteados na primeira vez e guardados em hexadecimal em `user://identity.key`. O número separa cópias do jogo abertas no mesmo PC: é a primeira porta TCP livre a partir da 7790 em `127.0.0.1`, contada do zero e segurada enquanto o jogo está aberto |

  A credencial vai só para o host, e os outros clientes recebem só a identidade: quem visse a credencial de alguém entraria no lugar dele. No ENet ela viaja sem cifra, o que basta para dev em LAN.
- **Antes de entrar, a porta (M1.7):** `RoomDoor` usa a autenticação do `SceneMultiplayer`, que acontece antes de qualquer RPC, porque versões diferentes podem não ter as mesmas. O cliente manda `{"version": String, "credential": String}` em JSON UTF-8, com a credencial vazia na Steam. Com a mesma `application/config/version`, o host o deixa entrar. Com outra, responde `{"version": String}` com a dele e desliga, e o menu mostra as duas. **Esse formato nunca muda:** é a única conversa que duas versões precisam entender. Quem já está na sala não vê quem foi recusado.
- Convite Steam (overlay/amigos) é o fluxo de "jogar com amigos"; IP/código é só dev/pré-Steam.
- **Orçamento de rede medido, não presumido:** valores do spike M1.0 na §7.1; o gate M1 registra ali os de rede real. Os limiares de aprovação vivem em `docs/PROGRESS.md` (fonte única).
- **Desconexão de cliente (M1.7):** durante a partida o lugar continua dele até o fim da noite, e só a mesma identidade entra nele. Quando a noite acaba (M2.1), o lugar e o assento de quem não voltou ficam livres, e ele ainda pode entrar como qualquer outro. Quem estava a bordo fica "ausente" no assento (§7.2). O jogo de quem caiu oferece "Voltar para a sala".
- **Desconexão do host (M1.7):** encerra a sessão para todos, sem migração de host no MVP. Os clientes leem "O anfitrião fechou a sala." se ele saiu e "A conexão com o anfitrião caiu." se ele sumiu.

### 7.1 Contratos e números do spike M1.0

Contratos que saem das medidas:

- **Vassoura nos clientes (M1.3):** o host manda posição, rotação e velocidade a 30 Hz por RPC `unreliable`. O cliente descarta o que chega fora de ordem e desenha 100 ms atrás do pacote que chegou com menos atraso, não do relógio do host: na tela, a vassoura fica o atraso da rede mais 100 ms no passado. Sem pacote novo, extrapola pela velocidade por no máximo 250 ms. Se a rota ficar mais lenta que o pacote menos atrasado lembrado (troca de relay, Wi-Fi ocupado), o cliente percebe porque o buffer esvazia e recua o relógio de exibição até voltar a interpolar, em vez de extrapolar e corrigir a cada pacote até a lembrança apagar; enquanto extrapola, a rotação continua girando pela velocidade angular dos dois últimos pacotes, sem degrau na taxa de pacotes.
- **Passageiro (M1.3):** nos clientes o mago sentado fica preso pela transformação **local**, como filho do marcador do assento, e por construção não sai dele. Copiar a posição global em `_physics_process` deixa o mago até 0,31 m fora do assento (medido).
- **Voz (M1.5):** deve ir direto de um jogador para o outro, nunca repassada pelo host fora da LAN de dev: um salto coube no limite, dois não. No two-voip: `audio_buffer_lag_time_target` 0,06 e `lead_time` 0. O som vai por `unreliable`; os pacotes de controle, início e fim da frase, vão por `reliable`. O início e o primeiro som vão também repetidos em `unreliable` junto dos três pacotes seguintes, e quem ouve ignora o início repetido; sem isso, perder um deles atrasa ou cala a frase inteira.
- **Nunca `unreliable_ordered`:** o `SteamMultiplayerPeer` do GodotSteam envia esse modo como confiável (lido no código-fonte, não medido), e um pacote perdido segura os seguintes. Estado contínuo e som da voz usam `unreliable`. A única exceção é a despedida do host (`close_room`), que na Steam precisa mesmo chegar.
- **ENet (M1.1, M1.7):** as duas pontas chamam `throttle_configure(1, 32, 0)` e `set_timeout(0, 5000, 5000)` em cada conexão. Sem o primeiro o ENet descarta por conta própria pacotes `unreliable` quando o atraso varia; sem o segundo ele espera até 30 s por quem sumiu.
- **Quem some sem avisar (M1.7, medido matando o processo):** as duas pontas percebem em 5 a 11 s, mesmo com 250 ms de RTT e 5 % de perda e mesmo que o jogo tenha travado logo depois de entrar. O limite do ENet é 5 s, mas ele só confere quando reenvia algo. Com os tempos de fábrica passava de 28 s.
- **Quem volta antes de o host perceber a queda (M1.7):** no ENet o host corta a conexão velha no mesmo quadro em que o jogador entra. Esperando a confirmação do jogo morto, ela durava mais 4,8 a 6,7 s (medido). Na Steam o jogador só entra depois que a conexão velha acaba, porque a biblioteca da Valve segura a chamada nova até lá, sem avisar o jogo. Ela desiste de quem sumiu em 10 s: quem ligou de novo 3 s depois de cair esperou mais 8,2 s (medido pelo relay, com sessões anônimas).
- **O host se despede (M1.7):** ao fechar a sala ou o jogo, o host manda `close_room` cinco vezes em 50 ms e larga as conexões calado, porque o aviso do próprio ENet apaga no cliente o que chegou junto. Em 40 saídas com 150 ms e 2 % ou 250 ms e 5 %, nenhum cliente levou mais de 0,2 s para voltar ao menu; antes, alguns passavam de 30 s. Na Steam a mensagem vai uma vez só, e o host espera 100 ms antes de fechar (não provado com contas reais).
- **Host sem rede (M1.7):** quando o computador do host fica sem rede nenhuma, o ENet fecha a sala na hora, sem volta. O host lê "Este computador ficou sem rede.".
- **Endereço onde ninguém responde (M1.1):** o ENet sozinho leva cerca de 31 s para desistir; o `NetworkManager` desiste em 6 s. Na Steam ele espera 15 s, porque a primeira conexão também procura o relay mais próximo (`join_timeout_sec` de cada transporte).
- **Steam (M1.6):** o endereço da sala é o SteamID64 do host, sem lobby da Steam. O convite (`inviteUserToGame`) e o "Entrar no jogo" da lista de amigos (chave `connect` do rich presence, só enquanto há sala) levam o mesmo endereço. Convite para a sala em que o jogador já está é ignorado, senão o host que o aceitasse fecharia a própria sala.
- **Quem pode entrar (M1.6):** a sala não tem senha. Quem tem o jogo e sabe o SteamID64 do host, que é público, consegue pedir para entrar mesmo sem convite.
- **Só pelo relay (M1.6):** a conexão direta (ICE) fica desligada. Ninguém abre porta e nenhum jogador descobre o IP do outro; o preço é o caminho passar sempre por um servidor da Valve (lido na documentação da Valve; medir com contas reais).
- **De cliente para cliente, direto (M1.6):** na Steam o host não repassa nada entre clientes. O `sync_room` diz a cada um o SteamID64 dos outros, e o de menor `peer_id` liga para o outro, também só pelo relay. Só um liga: com os dois ligando ao mesmo tempo, o GodotSteam pode fechar a conexão que a Steam acabou de juntar. Ligação que cai, ou que a Steam recusa, é refeita depois de 1 s, enquanto os dois estiverem na sala sem ligação entre eles: a Steam só aceita uma por par e recusa a segunda (lido no código da Valve).
- **Só quem está na sala (M1.6):** o jogo de cada cliente atende quem ligar, porque o GodotSteam aceita qualquer um e deixa quem liga escolher o `peer_id`. Por isso cada cliente confere, assim que a conexão abre, se o SteamID64, que vem da Steam, é o que o host deu para aquele `peer_id`, e desliga se não for. Quem sai da sala também é desligado.
- **RPC de cliente para cliente (M1.6):** a conexão entre dois clientes abre um pouco depois de eles se verem na sala e pode cair sozinha. Antes de enviar, confira `multiplayer.get_peers()`. No ENet, o Godot continua repassando pelo host.
- **Conexões no registro (M1.8):** `SteamRouteLog` (`autoload/steam_route_log.gd`) escreve no log do jogo uma linha quando cada conexão da Steam abre, outra a cada 10 s e outra quando ela acaba: se passa pelo relay, por qual, o ping, quanto do que foi enviado chega e o motivo do fim. A tela não mostra nada disso. É dali que o teste com amigos ([`TESTE_COM_AMIGOS.md`](TESTE_COM_AMIGOS.md)) tira os números do gate M1.
- **A Steam começa com o jogo (M1.6):** o `project.godot` a inicia antes de a janela abrir, senão o overlay não aparece (documentação da Valve, não medido). Quem abre a Steam depois do jogo precisa reiniciar o jogo, e o menu diz isso.

Medido em 24/12/2026 com 1 host e 3 clientes no mesmo PC Linux, atraso, variação e perda simulados (`tc netem`), vassoura de produção em 67 m de voo reto a até 8,8 m/s. As faixas cobrem todas as execuções com os ajustes acima:

| Medida | 150 ms ±20, perda 2 % | 250 ms ±20, perda 5 % | Limite |
| --- | --- | --- | --- |
| Maior correção da vassoura em um quadro, interpolação manual | **até 0,014 m** | **até 0,014 m** | 0,5 m |
| Idem, netfox | 0,15 a 0,28 m | 0,20 a 0,38 m | 0,5 m |
| Idem, sem suavização (controle) | 0,42 a 0,66 m | 0,43 a 0,99 m | 0,5 m |
| Maior congelamento: manual / netfox / sem suavização | 0 / 83 / 83 ms | 0 / 84 / 133 ms | - |
| Atraso da vassoura na tela (mediana): manual / netfox | 166 a 179 / 102 a 114 ms | 217 a 229 / 159 a 166 ms | - |
| RTT medido no jogo, p50 / p95 | 167 / 183 ms | 267 / 283 ms | gate: relay real |
| Perda medida no jogo | 0,9 a 2,8 % | 3,5 a 7,5 % | gate: relay real |
| Upload do host com os 4 falando e a voz passando por ele (teto) | 494 kbit/s, 658 pacotes/s | 487 kbit/s, 648 pacotes/s | - |
| Upload do host, sem voz | 191 kbit/s, 214 pacotes/s | não medido | - |

Voz da entrada do microfone à saída do alto-falante, em dispositivos virtuais, por ENet com 150 ms ±20 de RTT (limite: 300 ms). "Um salto" é um cliente falando para o host, a mesma distância de rede de uma ligação direta:

| Caso | Resultado |
| --- | --- |
| Um salto, perda 2 % | 214 a 255 ms em 21 gravações, nenhuma cortada |
| Um salto, perda 8 % | 209 a 276 ms em 25 gravações, nenhuma cortada |
| Dois saltos, cliente a cliente pelo host, perda 2 % e 8 % | 296 a 359 ms em 15 gravações: estoura o limite |
| Um salto, two-voip com valores de fábrica | cerca de 900 ms |
| Volume a 2 / 10 / 25 m (`unit_size` 6, `max_distance` 40) | -19 / -28 / -42 dB |
| Palavras reconhecidas por transcrição automática a 2 / 10 / 25 m | 91 a 94 / 88 / 88 %; com a voz desligada, 0 |

Relay da Steam com o app de testes 480, medido em 24/12/2026 entre duas máquinas do GitHub, com sessões anônimas, conexão direta desligada e 60 s de tráfego (em cada sentido, 240 mensagens de 64 bytes por segundo: 210 numeradas e 30 ecos que medem o RTT):

| Medida | Resultado |
| --- | --- |
| Caminho informado pela Steam | relay nas duas pontas, o mesmo `iad` (Estados Unidos) |
| Controle: só os relays da Valve bloqueados | entra na Steam, mas as pontas não se conectam |
| RTT medido no jogo, p50 / p95 | 14 / 14 ms; o ping informado pela Steam é 2 ms |
| Perda | 0 em 12.600 mensagens numeradas por sentido |
| Upload de cada ponta, informado pela Steam | 163 kbit/s para 123 kbit/s de dados: cerca de 21 bytes a mais por mensagem |

O atraso e a perda daqui não servem de estimativa para o Brasil: as duas máquinas estavam ao lado do mesmo relay.

O que continua **não provado**:

- **Fora deste protótipo:** voz direta entre dois clientes e two-voip no transporte Steam do jogo (M1.6; a §7.4 mede o two-voip pelo relay, com o ENet por dentro). A sonda do relay usa o GodotSteam Server 4.13 com sockets crus, não o GodotSteam 4.24 escolhido nem o `SteamMultiplayerPeer` dele (M1.6).
- **Sem app id próprio:** convite e overlay com o nome do jogo e que abram o jogo fechado, e distribuição pela Steam. O app 480 é compartilhado por todos os desenvolvedores: por isso o jogo ignora, sem avisar, convite que não traga um SteamID64.
- **Sem contas Steam conectadas (fica para o teste com amigos, com a build do M1.8):** convite entre amigos, "Entrar no jogo" e `SteamMultiplayerPeer` de ponta a ponta, com o relay em todas as ligações, incluindo entre dois clientes. Os testes do CI usam um transporte falso por ENet no lugar da Steam.
- **Sem casas e pessoas reais (gate M1):** NAT de casa, NAT simétrico, atraso entre cidades do Brasil, voz julgada de ouvido, microfones, fones e placas de som reais.

### 7.2 Magos em rede (M1.2)

Cena `scenes/main/online_world.tscn`, nó `WizardCrew` (`scenes/player/wizard_crew.gd`).
Cada computador tem um `WizardPlayer`, o do próprio jogador, e um `RemoteWizard` para cada um dos outros.

| RPC (`WizardCrew`) | Direção e modo | Parâmetros | Quando | Validação |
| --- | --- | --- | --- | --- |
| `request_enter` | cliente→host, `reliable` | nenhum | A arena do cliente terminou de carregar | Quem está na sala, uma vez só. Antes disso o host não manda nada para ele |
| `request_move` | cliente→host, `unreliable`, 30 Hz | `move: PackedByteArray` (`BodySnapshot`, 33 bytes, dois deles de `flags`) | Sempre | Vale só para o mago de quem enviou. Tamanho errado, número inválido e pacote atrasado são ignorados; o resto passa pelo `MovementReferee` |
| `share_moves` | host→cliente, `unreliable`, 30 Hz | `moves: Dictionary[int, PackedByteArray]` (`peer_id` → `BodySnapshot`) | Sempre, sem o mago de quem recebe | Só o host pode chamar |
| `place_wizard` | host→cliente, `reliable` | `teleports: int`, `position: Vector3` | O host o levou de volta para a vassoura (§7.6), ou ele disse estar onde não podia | Só o host pode chamar |

- **Vai o lugar, nunca a tecla:** o próprio mago anda na hora e o cliente conta ao host onde ele ficou. O código de rede não lê o `PlayerInput`: uma tecla só aparece na primeira leitura de cada quadro (PR #21), e quem lesse de novo a perderia.
- **O que o host aceita:** até 12 m/s, somados por no máximo 1 s sem notícias; queda não conta, e uma recusa não renova a soma. Lugar dentro de `world_static` é recusado. Quem é recusado volta para o último lugar aceito.
- **O que isso não impede:** um jogo adulterado ainda anda a 12 m/s ou pula 12 m depois de 1 s parado. Só o mago dele muda de lugar.
- **Voltar do abismo:** só o host devolve um mago, o de um cliente inclusive (§7.6). `teleports` sobe a cada devolução, e o que o cliente mandou antes de saber dela não vale mais.
- **Sem fôlego (M2.9):** `Flag.WINDED` do `BodySnapshot` diz que a estamina está abaixo de 35 %. Cada computador toca a ofegância do mago no lugar dele, a pé ou a bordo.
- **O mago dos outros:** aparece 100 ms atrás, com as regras da §7.1 (`SnapshotBuffer`), e pula para onde o host o colocou, sem deslizar. É sólido para quem anda contra ele, mas deixa de ser enquanto está dentro do mago local, para nunca o empurrar.
- **Quem cai a bordo (M1.7):** o mago dorme no assento, no grupo `asleep` e com "(ausente)" no nome, e não obedece a ninguém. Quando o jogador volta, com outro `peer_id`, o mesmo mago acorda e passa a ser o dele. Se a noite acabar antes, o mago some (M2.1).
- **Quem cai a pé:** o mago some e a caixa que ele segurava fica ali. Quem volta nasce no ponto do lugar dele na sala.
- **O que ele ergue para ler (M2.4):** os bits 7 e 8 de `flags` são a `RaisedPage.Page` do mago (`NONE`, `BOOK`, `CONTRACT`), acima dos `Flag`. Os outros veem o livro abrir ou a folha desenrolar nas mãos dele.
- **Relógio do emissor:** o carimbo sobe um passo igual por tick de física e nunca passa do relógio real. Ao carregar a arena o Godot roda 8 ticks num quadro só; um carimbo 130 ms adiantado apagaria os 100 ms de folga de quem recebe.
- **Ainda não é do host:** o chapéu e a barba que caem são só desenho na tela dos outros, e cada um pega de volta os seus. Passam ao host junto com os itens (tabela acima).

### 7.3 Vassoura em rede (M1.3)

Nó `BroomSync` (`scenes/vehicles/broom_sync.gd`) em `online_world.tscn`, depois do `WizardCrew` e da vassoura.
Só o host simula a vassoura, o escudo, a isca, o guincho e o Modo Guindaste. Nos clientes os corpos ficam congelados e o `BodyMirror` (`autoload/body_mirror.gd`) os move pelas regras da §7.1.
A `linear_velocity` deles é a do host em qualquer ponto do tick, então câmera, assentos e efeitos a leem sem depender da ordem.
Mova esses corpos só pelo `BodyMirror`: mudar a posição por fora soma esse movimento à velocidade lida.

| RPC (`BroomSync`) | Direção e modo | Parâmetros | Quando | Validação |
| --- | --- | --- | --- | --- |
| `request_act` | qualquer jogador→host, o host inclusive, `reliable` | `act: SeatController.Act` (`BOARD`, `LEAVE`, `SWAP`, `VERB`, `WINCH`, `CRANE`, `HORN`, `FLIGHT`), `aim: Vector3` (para onde a câmera olha) | O jogador embarca, desembarca, pede troca ou usa um verbo do assento | Vale só para o mago de quem enviou, que não pode estar tombado nem escorregando. O `BroomReferee` confere distância (4,7 m, com folga para o atraso), âncora, mãos vazias (ajudar a carregar também as ocupa), assento livre, verbo do assento e recarga |
| `request_fly` | cliente→host, `unreliable`, 30 Hz | `tick: int`, `axes: Vector2` (guinada, altitude), `turbo: bool`, `brake: bool` | Enquanto está sentado | Pacote atrasado e número inválido são ignorados; os eixos são limitados a ±1. O assento decide o que vale. Depois de 0,5 s sem notícia, os controles soltam |
| `refuse` | host→quem pediu, `reliable` | `reason: StringName` | O pedido não pode ser atendido | Só o host pode chamar; o HUD mostra o motivo |
| `share_crew` | host→cliente, `reliable` | `seats: PackedInt32Array` (de quem é o mago em cada assento, pelo lugar na sala, de 0 a 3; -1 = livre), `wanted: PackedInt32Array` (assento que cada um pediu, -1 = nenhum), `flight: BroomData.Flight` (§4.4) | A cada mudança e quando alguém entra na arena | Só o host pode chamar |
| `share_broom` | host→cliente, `unreliable`, 30 Hz | `broom: PackedByteArray` (`BodySnapshot`), `gauges: PackedByteArray` (carga do turbo, carga do escudo, quantas vezes a buzina tocou, de 0 a 255 em círculo, e, nos voos de puxar da §4.4, dois bytes por assento com a mão dele), `bait: PackedByteArray` (`BodySnapshot`, vazio sem isca), `hook: PackedByteArray` (`BodySnapshot`, com o `Winch.State` em `flags`; vai também com o gancho recolhido) | Sempre | Só o host pode chamar |
| `show_hit` | host→cliente, `reliable` | `speed: float`, `hit: Hit` (`WOBBLE`, `BLOCKED`, `HARD_LANDING`, `CARGO_LOST`, `CARGO_HELD`) | A vassoura bateu, e o que isso fez com a carga do cesto | Só o host pode chamar |

O `WizardCrew` ganhou duas, porque é o host que derruba quem está a bordo: `tumble_wizard(impulse: Vector3, duration: float)` e `knock_cosmetic(slot: StringName, velocity: Vector3)`, do host para o dono do mago, `reliable`.

- **Tamanho do grupo:** os assentos seguem o número de jogadores na sala, contando quem está ausente a bordo. Com um só, é o assento do Treino Livre, que faz tudo e não tem com quem trocar. Com a vassoura no ar a mudança espera o pouso.
- **Assento:** cada um pega o primeiro livre, na ordem em que embarca. O mago sentado é preso ao assento em cada computador; o lugar que ele manda por `request_move` não conta enquanto está a bordo.
- **Troca de assento:** pedir leva na hora para o próximo assento se ele estiver livre ou com alguém ausente. Ocupado, quem está nele tem 5 s para aceitar apertando a mesma tecla: ninguém perde o controle sem querer. Pedir de novo passa para o assento seguinte, e qualquer mudança na tripulação cancela os pedidos.
- **Fora do assento:** quem troca escorrega por no máximo 1,8 s, puxado por um ímã que fica mais forte e jogado pelas freadas e batidas da vassoura. Enquanto isso o assento dele não obedece a ninguém, e quem ele atropela também sai do lugar por um instante.
- **Escudo:** fica erguido 2,5 s e absorve uma batida de frente (até 53° para cada lado do nariz); recarrega em 5 s. De lado, por trás e no pouso ele não ajuda.
- **Isca:** uma galinha de corda que pula e grita por 8 s, uma por vez. Cada grito é um ruído de 15 m (§5.5). A layer dela é nenhuma e a mask é só `world_static`.
- **Quem cai da sala** continua no assento, sem comandar nada (§7.2), e os outros seguem voando. Se só sobrarem ausentes a bordo, a vassoura desce como se estivesse vazia e ancora onde parar, mesmo atravessada sobre um objeto. Quando a noite acaba, o `BroomSync` do host solta o assento deles (M2.1).
- **Guincho:** é do assento 2 na dupla (que também freia no Ctrl), do 3 no trio e do 4 no quarteto. O host mira com a câmera de quem pediu e com os olhos do mago dele.
- **Modo Guindaste:** é de quem dirige. O estado viaja no bit `Flag.CRANE` do `BodySnapshot` da vassoura.
- **Buzina Arcana:** é do piloto no layout de quatro assentos, e de quem vai na frente nos voos 2 e 3 da dupla (§4.4). Os outros recebem uma recusa que explica. É um ruído de 25 m (§5.5).
- **Segurar carga escorregando:** uma batida em voo a partir de `BroomData.cargo_spill_speed` (6 m/s) derruba o que está no cesto, a menos que alguém esteja fora do assento naquele instante, trocando de lugar: esse segura tudo.

Correção da vassoura medida em 24/12/2026 com `tests/broom_sync_check.gd`, em dois jogos no mesmo PC Linux com atraso, variação e perda simulados (`tc netem`), até 8,7 m/s, o pior de seis execuções de cada caso ou mais. O limite do gate é 0,5 m:

| Maior correção em um tick | Mesmo PC | 150 ms ±20, perda 2 % | 250 ms ±20, perda 5 % |
| --- | --- | --- | --- |
| Reta com turbo | 0,003 m | 0,012 m | 0,009 m |
| Curva com turbo | 0,004 m | 0,014 m | 0,014 m |
| Freada | 0,004 m | 0,006 m | 0,006 m |
| Mago fora do assento | 0 | 0 | 0 |

### 7.4 Voz por proximidade (M1.5) e na sala (M2.21)

Autoload `Voice` (`ProximityVoice`, cena `scenes/voice/proximity_voice.tscn`), um só para a sala e a partida.
Fica fora das cenas porque trocar de cena fecharia o microfone, e porque o RPC precisa do mesmo caminho em quem já entrou na arena e em quem ainda está na sala.
Cada computador tem um `VoiceMicrophone`, o do próprio jogador, e um `WizardVoice` para cada um dos outros jogadores da sala.
O microfone abre ao entrar numa sala e fecha ao sair dela.
O áudio é o do two-voip v7.0.2 com os ajustes da §7.1: Opus mono a 48 kHz, quadros de 20 ms e 12 kbit/s.

| RPC (`ProximityVoice`) | Direção e modo | Parâmetros | Quando | Validação |
| --- | --- | --- | --- | --- |
| `hear_sound` | jogador→jogador, `unreliable` | `packet: PackedByteArray` | Cada 20 ms de fala. Os três pacotes depois do primeiro som levam junto uma cópia do início da frase e do primeiro som | Só toca na voz de quem enviou, e só se ele está na sala. Pacote acima de 1.000 bytes é ignorado |
| `hear_control` | jogador→jogador, `reliable` | `packet: PackedByteArray` | A frase começa, pula um silêncio ou termina | A mesma do som, e o tipo de cada campo. O início só vale com o formato de áudio deste jogo. Repetido é ignorado |
| `request_start` | jogador→jogador, `reliable` | nenhum | Dez sons seguidos chegaram sem o início da frase: quem ouve acabou de entrar | Quem está na sala |

- **Exceção à host-autoridade:** a voz não muda o mundo, então vai de cada jogador para cada um dos outros, sem o host decidir nada. Quem escolhe o caminho é o transporte: no ENet, o Godot repassa pelo host o que vai de um cliente a outro.
- **Na Steam a voz entre dois clientes vai direto (M1.6)**, como o resto do que um cliente manda a outro (§7.1), porque repassada pelo host ela estoura os 300 ms. O atraso desse caminho direto ainda não foi medido.
- **Na sala:** todos soam como a 2,2 m e bem à frente, sem distância nem lado. É a distância entre dois vizinhos no começo da partida, então o volume não salta na passagem. Quem ainda não tem mago na arena é ouvido assim também.
- **Na partida:** o `ArenaVoice` (`scenes/voice/arena_voice.tscn`, em `scenes/main/online_world.tscn`) põe cada voz no mago dela, e cuida do abismo e do painel. O painel e o do orelhão (§12.1) são `SidePanel` (`scenes/main/side_panel.gd`): escolhas num canto da tela, com a partida correndo atrás e os controles do mago quietos.
- **Distância:** é a dos dois magos, não a da câmera, que fica metros atrás. A direção é a de quem fala na tela. `unit_size` 6 e `max_distance` 40, no bus `Voice`: a partir de 40 m, silêncio.
- **Abismo:** o microfone fecha quando o mago está em `GreyboxArena.is_in_abyss` (§7.6) e reabre quando o host o devolve. A bordo da vassoura ninguém está caindo, por mais baixo que ela voe.
- **Microfone aberto por padrão:** a detecção de voz do two-voip abre a transmissão. No modo de segurar para falar, só `voice_ptt` abre.
- **Microfone que não funciona:** se o aparelho não abre ou fica 2 s sem entregar som, o painel diz o que conferir. No Windows, um botão abre a tela de permissão do sistema. Quando a janela do jogo volta a ter foco, ele tenta abrir de novo.
- **Atraso que se acumula:** uma frase que começou atrasada continuaria atrasada até o fim. Se no último segundo todos os sons chegaram com mais de 60 ms de folga, o resto toca um pouco mais rápido (até 1,08×) até recuperar.
- **Chapéu e barba:** `WizardVoiceModifier` soma o tremor às molas da camada de vida, com o RMS do que está sendo ouvido naquele instante. No próprio mago, é o RMS do microfone enquanto transmite.
  Só fala balança: o RMS precisa passar de 0,05 por 0,1 s seguido, e a partir daí o tremor segue a voz até 1 s depois da última vez. O clique de uma tecla abre a transmissão, mas acaba antes disso.
  A detecção que abre a transmissão não mudou, então os amigos continuam ouvindo o que ouviam, inclusive o teclado. Alguém falando perto do microfone ainda balança o chapéu: para o jogo, é uma voz como a do jogador.
- **Volume de cada amigo (M1.7):** fica salvo pela identidade estável (§7) e vale nas próximas sessões, seja qual for a ordem de entrada. De perto também: 50 % são 6 dB a menos, e 200 % são 6 dB a mais. O mudo do próprio microfone vale até fechar o jogo, em todas as salas e partidas.
- **Eco (M2.20):** o corte de eco do two-voip fica sempre ligado, para quem joga com caixa de som. Ele compara o microfone com o som do jogo, lido por um `AudioEffectCapture` que o two-voip põe no fim do bus `Master`: som que não passe por ali volta como eco.
- **O som da caixa não pode chegar atrasado ao corte:** 20 a 40 ms já bastam para o eco voltar em alguns PCs. O atraso cresce quando o som da caixa falha ou quando o relógio dela corre mais que o do microfone, e o two-voip não o recupera. Por isso, uma vez por segundo, `VoiceMicrophone` descarta o que sobrou.
- **O corte precisa aquecer antes de alguém falar:** um corte novo trata como eco tudo o que a caixa toca, até o ambiente, e leva junto as primeiras palavras do jogador. Ele só para depois de 6 s de som sem eco nenhum. Por isso `VoiceMicrophone` lhe dá 10 s de som ao abrir o jogo, e de novo quando o aparelho muda de taxa. Custa uns 70 ms. O microfone desse aquecimento leva um chiado fraco: com silêncio puro, o corte tiraria mais de quem fala junto com o amigo.
- **O som do jogo nunca é igual dos dois lados:** o corte recomeça do zero quando o som passa de mono para estéreo, e outra vez depois de 5 min em mono. O `AudioEffectPanner` do bus `Master` deixa os lados 0,02 % diferentes, o que ninguém ouve. Sem ele, a perda volta para quem espera na sala.
- **Saída 5.1 ou 7.1:** o corte não funciona, porque o Godot grava todos os pares de canais no mesmo `AudioEffectCapture`, um depois do outro. O eco volta como antes, e a voz não piora.

Medido em 24/12/2026, da entrada do microfone de um jogo à saída do alto-falante do outro (limite: 300 ms).
As medidas são de antes de a vassoura do M1.3 entrar na partida.
Os aparelhos de áudio são virtuais, a voz é sintética, e as palavras foram conferidas por transcrição automática.

Três jogos no mesmo PC Linux, por ENet, com 75 ms ±10 de ida e perda de 2 % simulados, duas frases por caso:

| Caso | Atraso: mediana de cada frase (maior) | Volume | Palavras |
| --- | --- | --- | --- |
| 2 m | 214 e 221 (229) ms | -17 e -21 dB | quase todas certas |
| 10 m | 195 e 208 (213) ms | -29 e -30 dB | quase todas certas |
| 25 m | 213 e 215 (220) ms | -44 e -45 dB | algumas trocadas |
| Caindo no abismo | - | silêncio | nenhuma |
| Entre dois clientes, repassada pelo host (só no ENet, desde o M1.6) | 311 a 321 ms: **estoura o limite** | - | - |

Com caixa de som aberta (M2.20), dois jogos no mesmo PC Linux, com a rede e os aparelhos virtuais do caso acima, os sons do jogo ligados e a vassoura já na partida.
Entre a caixa e o microfone entra a acústica de quatro PCs reais, tirada das gravações públicas do [AEC Challenge](https://github.com/microsoft/AEC-Challenge) da Microsoft.
São três frases do amigo por PC, e depois frases de quem está com a caixa:

| | Sem o corte | Com o corte |
| --- | --- | --- |
| Tempo em que o amigo se ouve de volta enquanto fala | 70 a 79 % | 0 a 20 %, metade das frases até 3 % |
| Palavras dele reconhecidas nesse retorno | 50 a 94 % | nenhuma em 11 das 12 frases, 11 % na outra |
| Atraso até a caixa de som: mediana por PC (maior) | 219 a 231 (244) ms | 231 a 238 (254) ms |
| Atraso até o amigo: mediana por PC (maior) | 203 a 239 (250) ms | 231 a 235 (245) ms |
| Palavras de quem está com a caixa, falando sozinho | 83 a 94 % | 83 a 89 % |
| Palavras de quem está com a caixa, com os dois falando juntos | 72 a 89 % | **17 a 89 %** |

Desde o aquecimento do corte, nos mesmos quatro PCs, com oito jogos de cada versão medidos no mesmo dia:

| | Sem o aquecimento | Com o aquecimento |
| --- | --- | --- |
| Tempo em que o amigo se ouve de volta enquanto fala | 0 a 26 %, média de 7 % | 0 a 18 %, média de 3 % |
| Palavras dele reconhecidas nesse retorno | nenhuma em 23 das 24 frases | nenhuma nas 24 frases |
| Maior atraso, até a caixa ou até o amigo | 275 ms | 259 ms |
| Palavras de quem está com a caixa, com os dois falando juntos | 61 a 94 %, média de 80 % | **33 a 100 %, média de 71 %** |

O aquecimento tem dois custos, só com caixa aberta: a última linha da tabela, e mais eco nos primeiros 5 s de um amigo que fala logo ao entrar.
Nas gravações de 24 PCs, o tempo com som voltando nesses 5 s subiu de 24 para 31 % (média), e depois deles caiu de 15 para 11 %.

Com fone, o corte não mudou nem as palavras nem o atraso.
Nas gravações de 24 PCs reais, passadas pelo mesmo microfone do jogo, o tempo com som voltando caiu de 90 % para 8 % (mediana); no pior PC, de 100 % para 49 %.
Com o relógio da caixa correndo mais que o do microfone, acelerado para caber em 90 s, o amigo voltava a se ouvir em até 57 % do tempo sem o descarte, e em até 9 % com ele.
Falta conferir com gente de verdade, numa casa, com caixa e microfone de verdade.

Pela internet, entre um host Linux e um cliente Windows Server 2025, duas máquinas do GitHub que só se falavam pelo relay da Valve (app 480, sessões anônimas, conexão direta desligada).
O jogo é o de produção, por ENet, e um programa à parte leva os pacotes dele pelo relay.
O cliente devolve ao próprio microfone o que ouve; assim o host mede a ida e a volta num relógio só, e cada trecho é a metade:

| Ping da Steam | Ida e volta: mediana de cada frase (maior) | Cada trecho | Palavras depois da ida e da volta |
| --- | --- | --- | --- |
| 44 ms | 425 a 456 (480) ms | **212 a 228 (240) ms** | quase todas certas |
| 6 ms | 392 a 411 (445) ms | **196 a 206 (223) ms** | todas certas |

Na sala (M2.21), com o corte de eco ligado, três jogos no mesmo PC Linux, por ENet, 40 ms ±5 de ida e perda de 1 %, aparelhos virtuais e voz sintética:

| Caso | Medido |
| --- | --- |
| A mesma frase dita por cada um dos três | -15,4 a -16,8 dB em quem ouve |
| Atraso até o host e até o outro cliente | 196 a 222 ms e 245 a 261 ms, uma medida por frase |
| Alguém fala enquanto a arena abre | O microfone não é reaberto, e a frase perde de 0,20 a 0,24 s, enquanto o jogo carrega |
| Primeira frase de quem ainda ouviu pouco os amigos: sete jogos de dois, na sala e na partida, sem perda de pacotes | Nada se perde. Sem o aquecimento do corte de eco, sumiam de 0,04 a 0,26 s em cada um |

A perda é o tempo em que o jogo para para carregar, então depende do PC: desenhando sem placa de vídeo, a pausa foi de 2,9 s.
Com a pausa alongada de propósito para 0,9 e 2,2 s, o atraso voltou a 0,2 s logo na frase seguinte.
Falta medir num PC com placa.

Num PC com Windows 11, trocando a permissão na tela de ajustes do sistema: com ela desligada, o painel mostra a ajuda e o botão abre a tela certa.
Ligada de novo, o microfone volta quando o jogador volta ao jogo, sem reiniciar, tenha o jogo aberto antes ou depois do bloqueio.
A lista de aparelhos, segurar para falar, o mudo e um aparelho salvo que não existe mais também foram conferidos ali.

### 7.5 Caixas em rede (M1.4)

Nó `CrateSync` (`scenes/objects/crate_sync.gd`) em `online_world.tscn`, depois da vassoura; as caixas são os filhos de `Crates` (`scenes/objects/shared_crate.tscn`), e o número de cada uma é a ordem delas ali.
Só o host move caixas. O loot (§7.10) vai pelo mesmo caminho.
Os quatro carrinhos (`scenes/world/shopping_cart.tscn`) também: são caixas pesadas de metal, que a mão, o cesto, o guincho e as magias pegam. Não valem moedas, e a cada noite voltam para as vagas deles na ilha.
As sete minas de mola (§7.13) vão pelo mesmo caminho, mas nem a mão, nem o cesto, nem o guincho as pega.

| RPC (`CrateSync`) | Direção e modo | Parâmetros | Quando | Validação |
| --- | --- | --- | --- | --- |
| `request_hands` | qualquer jogador→host, o host inclusive, `reliable` | `act: PlayerHands.Act` (`GRAB`, `PUT_DOWN`, `THROW`, `TAKE_OUT`, `USE`, `STOP_USE`), `crate: int` (-1 quando não é pegar), `aim: Vector3` (para onde a câmera olha), `charge: float` (força do arremesso) | O jogador pega, solta, guarda, arremessa ou tira do cesto, ou aperta e solta a tecla de um item de uso (§7.10) | Vale só para as mãos de quem enviou, que não pode estar sentado nem tombado. Usar vale só para o que está nelas, qualquer que seja `crate`. Pegar exige caixa livre, ou pesada na mão de um mago só, a até 4,2 m do peito (com folga para o atraso) e sem parede no meio. Número inválido é ignorado |
| `share_holder` | host→cliente, `reliable` | `crate: int`, `holder: int` (`peer_id`, 0 = ninguém), `helper: int` (`peer_id` de quem segura a outra ponta, 0 = ninguém), `launch: Vector3` (velocidade com que saiu das últimas mãos) | A cada mudança e quando alguém entra na arena | Só o host pode chamar |
| `share_basket` | host→cliente, `reliable` | `crates: PackedInt32Array` (de baixo para cima), `laterals: PackedFloat32Array` (para que lado cada uma pesa) | A cada mudança e quando alguém entra na arena | Só o host pode chamar |
| `share_places` | host→cliente, `unreliable`, 30 Hz | `places: Array[PackedByteArray]` (`BodySnapshot` de cada caixa; em `flags`, a integridade em porcento nos 7 bits de baixo, o bit 7 para item ligado e, no byte de cima, o tipo do item: o lugar dele em `NightPool.KINDS` mais 1, ou 0 para nenhum; numa mina, `flags` é o `SpringMine.State`) | Sempre | Só o host pode chamar. Pacote atrasado ou com número inválido é ignorado |

- **Na mão ou no cesto:** a caixa acompanha o mago ou a vassoura com o mesmo código em todos os computadores (`CarryHands`, `BroomCargo`), então nunca fica para trás deles.
- **Solta ou no gancho:** nos clientes ela aparece 100 ms atrás, com as regras da §7.1, como a vassoura que a puxa.
  Quando corre a mais de 1 m/s, ela não empurra o mago local do cliente, como o mago dos outros (§7.2), a não ser quem está em cima dela.
  O mago tombado também passa por ela, ande ela ou não: quem a gangorra arremessa com o livro na mão bateria no livro atrasado (§7.14).
  Para os outros, parada, ela é sólida.
- **Dois ao mesmo tempo:** fica com quem o host ouviu primeiro; o outro recebe a recusa `&"crate_taken"`. Se a caixa é pesada, o segundo pega a outra ponta e a recusa é do terceiro.
- **Pesada a dois (M2.9):** a caixa continua na frente de quem a pegou, e os dois andam e pulam como com uma leve. Quem ajuda anda 20 % mais rápido, para não ficar para trás, e olha para a caixa. Ele larga com E, ao tombar, ao sentar ou a mais de 3,2 m dela, e quem a pegou segue sozinho.
- **Quem tomba ou sai da sala** larga a caixa ali mesmo.
- **Mago posto em outro lugar** (o host o devolve, ou a vassoura atraca em outra ilha) leva junto o que tem nas mãos.
- **Batida acima de 4 m/s (M2.7c):** as faíscas não passam pela rede.
  Cada computador acha a batida na velocidade da caixa que mostra (`scenes/vfx/fragile_hits.gd`), e isso é só visual: o dano ao loot é decisão do host (§7.10), não destas faíscas.
- **Nada se perde:** caixa, chapéu ou barba que passa do limite da arena volta ao `PropReturnPoint`. O Grimório é a exceção (§7.7).
- **Embarcar com a caixa na mão não dá:** guarde no cesto, com E perto da vassoura, ou solte antes.

Medido em 24/12/2026 com `tests/winch_sync_check.gd` e `tests/crate_sync_check.gd`, no mesmo PC Linux, dois a quatro jogos, com atraso, variação e perda simulados (`tc netem`).
A distância é a da caixa solta na tela de cada jogo até o caminho que ela fez no host, e a tabela traz a pior de três rodadas.
O limite do gate é 0,5 m:

| Maior distância | Mesmo PC | 150 ms ±20, perda 2 % | 250 ms ±20, perda 5 % |
| --- | --- | --- | --- |
| Rebocada e solta | 0,01 m | 0,06 m | 0,06 m |
| Içada pelo teto e levada | 0,01 m | 0,07 m | 0,07 m |
| Arremessada | 0,05 m | 0,05 m | 0,17 m |

### 7.6 Queda, resgate e ajuda (M2.9)

Nó `RescueSync` (`scenes/player/rescue_sync.gd`) em `online_world.tscn`, depois das caixas.
O host decide em que ponto da queda cada mago está (`RescueSync.Fall`), e cada computador mostra com o mesmo código: paraquedas, layer do guincho, avisos e a tela que escurece.

| RPC (`RescueSync`) | Direção e modo | Parâmetros | Quando | Validação |
| --- | --- | --- | --- | --- |
| `share_fall` | host→cliente, `reliable` | `slot: int` (lugar na sala), `fall: Fall` (`NONE`, `GLIDING`, `HOOKED`, `LOST`, `HOISTED`, `RESCUED`), `price: int` (resgate deste ciclo, 0 no treino livre) | A cada mudança e, para quem está caindo, quando alguém entra na arena | Só o host pode chamar |
| `request_call` | qualquer jogador→host, o host inclusive, `reliable` | nenhum | O jogador aperta `ping_wheel` enquanto plana | Vale só para o mago de quem enviou, planando, uma vez por segundo |
| `share_call` | host→cliente, `reliable` | `slot: int` | O chamado foi aceito: o balão Ajuda! aparece sobre o paraquedas (§7.8) | Só o host pode chamar |
| `request_help` | qualquer jogador→host, o host inclusive, `reliable` | `slot: int` (o amigo tombado) | E perto de um amigo tombado | Quem ajuda está de pé, fora do assento, de mãos livres e a até 3,9 m (com folga para o atraso). Um tombo só é encurtado uma vez |
| `share_help` | host→cliente, `reliable` | `slot: int` | A ajuda foi aceita | Só o host pode chamar. O computador de quem tombou corta pela metade o tempo que faltava |

- **Quem está caindo:** o mago fora do assento em `GreyboxArena.is_in_abyss(position)`, 1 m abaixo dos `SpawnPoints` do último `Haven` (§12.1). O chapéu abre logo abaixo da ilha onde o grupo está, seja qual for a altura dela.
- **6 s de paraquedas** (`GLIDING`): o chapéu abre e o mago desce a 0,8 m/s, com o direcional valendo. O guincho engata nele.
- **No gancho** (`HOOKED`): o tempo para, e o mago fica onde o gancho está em todos os computadores. O host não ouve onde o cliente diz estar. A 1,2 m do nariz da vassoura ele está a bordo (`HOISTED`), de graça, e o que tinha na mão vai para o cesto.
- **Mais 2 s** (`LOST`): o paraquedas fecha, o guincho não engata mais e a tela dele escurece.
- **Aos 8 s** (`RESCUED`): o grupo paga `EconomyManager.pay_rescue()`, o mago aparece no primeiro assento livre e o que tinha na mão fica para trás com 20 % a menos de integridade. Dali o item cai no abismo e volta ao `PropReturnPoint` como qualquer outro (§7.5). O Grimório não perde integridade: cai, e fica no balão à espera do resgate (§7.7).
- **Vassoura cheia:** só acontece quando a sala cresceu com ela no ar. O mago volta ao ponto de partida mais próximo.
- **Sozinho na base** (`Expedition.is_free_training()`): o resgate é de graça, `price` vai 0 e o saldo salvo do grupo não muda. Quem fica sozinho no meio da noite paga.
- **Treino no mesmo PC:** não tem `RescueSync`, e a arena devolve o mago na hora, como no M0.

### 7.7 Grimório, altares e Contrato (M2.4)

O Grimório é a terceira caixa de `Crates` (`scenes/objects/grimoire.tscn`): pegar, soltar, guardar, arremessar e içar passam pela §7.5, sem RPC próprio.
O nó `GrimoireSync` (`scenes/objects/grimoire_sync.gd`), de `online_world.tscn`, cuida do que está escrito nele e do resgate.
Só o host mede as cópias e o relógio.

| RPC (`GrimoireSync`) | Direção e modo | Parâmetros | Quando | Validação |
| --- | --- | --- | --- | --- |
| `share_book` | host→cliente, `reliable` | `copied: PackedInt32Array` (altares já copiados, na ordem), `copying: int` (o altar que está sendo copiado, -1 = nenhum), `drift_s: float` (segundos para o resgate, -1 = a salvo, 0 = perdido) | A cada mudança e quando alguém entra na arena | Só o host pode chamar |
| `share_bucket` | host→cliente, `reliable` | nenhum | O livro se perdeu na noite 1 do ciclo 1, e o grupo ainda não tinha o Balde furado | Só o host pode chamar. Cada computador põe `&"leaky_bucket"` em `cosmetics_unlocked` e avisa no HUD |

- **Altar pelo número:** a ordem do grupo `spell_altars` na árvore, igual em todos os computadores. O `IslandBuilder` mantém essa ordem, porque cria os módulos uma vez só (§7.12). O altar elevado é o último, porque o `PuzzleSync` vem depois da ilha na árvore (§7.14).
- **Copiar não tem pedido:** ficar 3 s com o livro nas mãos a até 2,6 m de um altar aceso. O host já sabe quem tem o livro e onde está, então não há intenção para forjar. Sair de perto, soltar o livro ou cair recomeça a conta.
- **A cópia se ouve** a 10 m do livro, duas vezes por segundo, até acabar (§5.5).
- **Um por altar por noite:** copiado, o altar apaga em todos os computadores até a próxima noite, mesmo que o livro se perca.
- **Livro (`Grimoire`):** `write(book)` põe nas páginas as magias, as cargas que ainda restam (§7.9) e quanto a Guilda paga, com as contas do `EconomyManager` (§5.3). Ele abre para quem o lê e enquanto copia.
- **Queda:** fora da arena, o livro não volta ao `PropReturnPoint`: o `GreyboxArena` emite `grimoire_fell`, e ele fica preso a um balão, com um farol e um relógio de 60 s, na altura de quem está na borda. A mão de alguém, o gancho do guincho ou a Troca de Lugar (§7.9) é o resgate. Quem cai com ele na mão continua com ele no paraquedas, e só o resgate pago o deixa para trás (§7.6). Depois disso ele some até a próxima noite.
- **Noite nova:** o livro volta em branco ao `BookStand`, ao lado do pouso da base, saindo de onde estiver, e todos os altares acendem. Isso é quando a venda fecha (§7.10): até lá, as magias copiadas ficam nele.
- **Contrato (`guild_contract.tscn`):** cada mago tem o seu, filho do `HandsController`. Não é item de pegar: é uma folha que desenrola nas mãos enquanto a tecla está apertada, com a noite, o ciclo, a cota, as moedas e a taxa que este computador ouviu do host (§5.3). Depois da primeira venda, abrir de novo mostra o verso, com os carimbos da noite, e a próxima vez a frente outra vez.
- **Recusas e avisos no HUD:** `&"book_taken"`, `&"book_adrift"`, `&"book_lost"`, `&"contract_hands_full"`.

`tests/grimoire_check.gd` joga tudo isso com três jogos no mesmo PC.

### 7.8 Sinais, saudação e legendas (M2.13)

Nó `ArenaSignals` (`scenes/signals/arena_signals.tscn`) em `online_world.tscn`, antes do `RescueSync`.
O jogador escolhe na roda (§2.4), o host confere, e todos os computadores mostram quem disse o quê e onde.
Pela rede vai só o número do sinal, a posição dele em `ArenaSignals.choices`, em sentido horário a partir do topo: Sobe!, Cuidado!, Ali!, Ajuda!, Desce!, Espera!, Beleza! e Saudação.

| RPC (`ArenaSignals`) | Direção e modo | Parâmetros | Quando | Validação |
| --- | --- | --- | --- | --- |
| `request_signal` | qualquer jogador→host, o host inclusive, `reliable` | `index: int` (qual sinal), `place: Vector3` (para onde o jogador olhava ao abrir a roda) | O jogador envia pela roda | Vale só para o mago de quem enviou, uma vez a cada 0,6 s. Número fora da lista, lugar inválido e lugar marcado a mais de 320 m do mago são ignorados |
| `share_signal` | host→cliente, `reliable` | `slot: int` (lugar na sala), `index: int`, `place: Vector3` | O sinal foi aceito | Só o host pode chamar |

- **Balão:** um por jogador, com a cor dele, sempre do mesmo tamanho na tela e visto através de paredes. Cuidado! e Ali! ficam 6 s no lugar apontado; os outros, 3,6 s sobre a cabeça de quem enviou. Fora da vista, o balão espera na borda da tela daquele lado. O sinal novo troca o anterior do mesmo jogador.
- **O chamado de quem cai** (§7.6) é o mesmo balão, com Ajuda!, sobre o paraquedas.
- **Saudação:** o `WizardGreeting` levanta o chapéu e leva a corneta de bolso à barba por 1,7 s, por cima do que o corpo estiver fazendo. Quem carrega uma caixa ou lê não tem mão livre: só o chapéu pula. O som sai do lugar do mago. O dos outros sinais toca igual para todos, porque quem está longe também precisa notar.
- **Legendas:** a `CaptionList` fica no canto da voz, em cima de quem está falando e mais alta que o aviso do pé da tela, e escreve os sons do mundo que têm `caption` (§5.2). Cada linha tem uma seta para o lado de onde veio o som, como a câmera vê: para cima é à frente, para baixo é atrás. Entram os sons a até 45 m, o alcance dos sons do mundo, por 3 s, e no máximo quatro linhas. O mesmo som de novo renova a linha dele. O que a Rádio Fenda anuncia (§7.16) não tem seta, porque vem de toda parte, e fica 0,06 s por letra, porque é mais longo. O nome de quem fala tem a mesma seta.
- **Ainda não:** ligar e desligar as legendas e escolher o tamanho delas é do M4.6, com o resto dos ajustes.

### 7.9 Magias (M2.5)

O nó `SpellSync` (`scenes/objects/spells/spell_sync.gd`), o último de `online_world.tscn`, conta as cargas e decide quem lança o quê.
Cada magia é um `SpellData` da lista `SpellSync.SPELLS` e uma cena que estende `SpellEffect`, na mesma pasta: `find` diz em quem ela pega, `act` a aplica no host e `show_cast` a mostra em todos.
Uma magia nova entra com um `.tres`, uma cena e uma linha na lista. `why_nothing` troca a recusa de quando não há em quem pegar.

| RPC (`SpellSync`) | Direção e modo | Parâmetros | Quando | Validação |
| --- | --- | --- | --- | --- |
| `request_cast` | cliente→host, `reliable` | `spell: int` (a posição em `SPELLS`), `aim: Vector3` (para onde a câmera olha) | Clique direito ou RT, a pé | A magia existe, `aim` é finito, o mago está fora da vassoura e do gancho e não está tombado; há carga, o descanso acabou e há alvo. O host procura o alvo de novo, da posição que ele conhece |
| `share_charges` | host→cliente, `reliable` | `left: PackedInt32Array` (cargas que restam, na ordem de `SPELLS`) | A cada mudança e quando alguém entra na arena | Só o host pode chamar |
| `show_cast` | host→cliente, `reliable` | `spell: int`, `slot: int` (quem lançou), `from: Vector3`, `to: Vector3`, `who: int` (o primeiro atingido: o lugar de um mago, 4 mais o número de um inimigo (§7.15), ou -1 = nenhum dos dois) | A cada magia lançada | Só o host pode chamar |

- **Cargas do grupo:** cada cópia no Grimório dá uma, e cada página arrancada equipada dá as dela (§4.4), até `max_charges`. Qualquer um lança, com o livro na mão de quem for. Livro perdido leva as cargas dele, e noite nova zera o que foi gasto.
- **Descanso de cada um:** depois de lançar, o mago espera o `cooldown` daquela magia para lançar qualquer outra. Os amigos não esperam.
- **Alvo:** quem está mais perto do centro da mira, dentro do alcance e sem parede no meio. Um anel violeta (`SpellSight`, a mesma `aim_ring.tscn` do guincho) marca o alvo só na tela de quem mira.
- **Fogo amigo:** sempre ligado, sem confirmação.
- **Inimigos (M3.6):** são alvo como um mago.
  O Empurrão e o carrinho puxado pelo Ímã os derrubam pelo `knocked_s` deles, a Troca de Lugar os troca com quem lançou, e a Levitação os deixa 6 s sem ação.
- **Mudar de lugar de uma vez:** magos e inimigos só por `BodyJump.to` (`scenes/main/body_jump.gd`), que `place_wizard` e `BaseEnemy.put` já usam.
  Mudar a posição direto faz a física tratar o corpo como se ele corresse até lá em um tique, e o loot que ele toca sai voando.
- **Ruído:** quem lança é ouvido a `noise_radius` metros (§5.5).

| Magia | Alcance | `cooldown` | `max_charges` | `noise_radius` | O que faz |
| --- | --- | --- | --- | --- | --- |
| Empurrão Telecinético | 7 m, em leque | 2 s | 4 | 8 m | Lança a 10 m/s todo mago a pé e toda caixa solta à frente; a caixa pesada sai a 60% disso. O mago tomba por 1,4 s, perde o chapéu e solta o que carregava |
| Troca de Lugar | 14 m | 3 s | 4 | 6 m | Troca quem lançou com um mago ou uma caixa. Amigo a bordo perde o assento para quem lançou. Livro no balão fica a salvo, e quem lançou cai no lugar dele. Não pega onde o mago não cabe |
| Levitação Instável | 14 m, ou em si mesmo sem ninguém na mira | 3 s | 4 | 4 m | Por 6 s a gravidade cai a 35%, com um salto na hora, o ar balança o mago e ele quase não manda na direção |
| Ímã Caótico (M3.5) | 10 m em volta, para onde quer que se olhe | 3 s | 4 | 10 m | Puxa todo metal solto da layer 11 até onde a magia foi lançada: o loot a 9 m/s, que não quebra ao chegar, só se bater em algo no caminho, e o resto a 14 m/s. O que não é loot derruba por 1,4 s o mago que estiver no caminho |

Os números são hipótese até a telemetria do M3.11, como os da §4.3.

- **Quem flutua:** a locomoção é de cada computador (§7.2), então a Levitação muda o `WizardAir` (`scenes/player/wizard_air.gd`) no jogo do próprio mago quando o `show_cast` chega. O mesmo `WizardAir` cuida da descida de paraquedas (§7.6).
- **O que o Ímã não puxa:** o que está na mão, no cesto ou no gancho, o que já está a até 1,4 m e o que está atrás de uma parede. Por isso ele não tira a peça de trás da `PowerDoor` fechada (§12.1).
- **Como ele puxa:** só o host move as coisas, com um `MagnetPull` para cada uma, e os outros jogos as veem pelo `share_places` (§7.5). A puxada acaba quando a coisa chega, fica presa ou depois de 2,5 s. A mina de mola (§7.13) vem em pé, a 14 m/s, e dispara embaixo de quem a chamou.
- **Recusas no HUD:** `&"spell_spent"`, `&"spell_resting"`, `&"spell_no_target"`, `&"spell_no_metal"`.

`tests/spells_check.gd` joga as três primeiras com três jogos no mesmo PC, e `tests/magnet_check.gd`, o Ímã com dois.

### 7.10 Loot, venda da noite e oficina (M2.6)

Três nós de `online_world.tscn`: o `LootSync` (`scenes/objects/loot_sync.gd`), a `NightSale` (`scenes/world/night_sale.gd`) e a `BroomShop` (`scenes/world/broom_shop.gd`).
Só o host mede dano, vende e soma. Os outros pedem e mostram.

| RPC | Direção e modo | Parâmetros | Quando | Validação |
| --- | --- | --- | --- | --- |
| `NightSale.request_page` | qualquer jogador→host, o host inclusive, `reliable` | nenhum | E ou X no guichê 1. Na apuração, a próxima página do livro, e nenhuma depois da última. Na preparação, a próxima escolha das páginas guardadas | A noite está numa das duas fases e o mago de quem enviou está no guichê (2,4 m, com folga para o atraso) |
| `NightSale.request_sale` | qualquer jogador→host, o host inclusive, `reliable` | nenhum | O segundo E ou X no guichê 2 | A noite está na apuração e o mago está no guichê 2 |
| `NightSale.share_page` | host→cliente, `reliable` | `torn: int` (posição no livro, -1 = nenhuma), `is_full: bool` (a página dessa magia já tem 2 cargas) | A cada escolha e quando alguém entra na arena | Só o host pode chamar |
| `NightSale.share_sale` | host→cliente, `reliable` | `total: int` (moedas da venda), `outcome: NightSale.Outcome` (`NIGHT`, `QUOTA_PAID`, `QUOTA_MISSED`), `stamps: PackedInt32Array` (§5.3) | A venda fechou, depois do `share_night` da noite nova | Só o host pode chamar |
| `BroomShop.request_broom` | qualquer jogador→host, o host inclusive, `reliable` | `id: StringName` | O segundo E ou X num estande | O estande existe, o mago está nele, há moedas e o modelo é melhor que o do grupo |
| `BroomShop.share_purchase` | host→cliente, `reliable` | `id: StringName` | A compra foi feita | Só o host pode chamar. Só o carimbo, o som e, para quem não está diante do estande, o aviso: a vassoura em si vem no `share_night` |

- **`LootItem`** (`scenes/objects/loot_item.tscn`): uma caixa da §7.5 com um `ItemData`. Mão, cesto, guincho e magias servem para ele sem código próprio. Um item novo é um `.tres` e uma cena com a forma.
- **Piscina da noite (M2.12):** a cada noite o host sorteia com o `NightPool` (`scenes/objects/loot/night_pool.gd`) de 6 a 10 peças, das quais 1 a 3 são destaques, sem repetir. Os `LootItem` da ilha são sempre 13, três deles para o que a rota acrescenta (§7.11), e mais dois são os baús de balão da travessia (§4.5), que o sorteio nunca tira; os que sobram ficam vazios, sem forma, sem colisão e fora do grupo `grabbable`. Cada peça começa inteira em um `loot_spots`, e nada da noite anterior continua, vendido ou não. O sorteio sai da seed da ilha (§7.12): voltar da Expedição Diária para a ilha do grupo traz de volta as mesmas peças, nos mesmos lugares. Os carrinhos (§7.5) voltam para os `cart_spots` na mesma hora.
- **Sucata:** Lata vencida 15, Peça quebrada 25, Bateria de carro 35 e Engradado de garrafas 45, que pede as duas mãos. É sempre mais da metade da noite.
- **Destaques:** os seis itens de uso da tabela abaixo. A chance de cada quantidade fica em `HIGHLIGHT_ODDS`, e a de cada item, no `spawn_weight`. Com os pesos de hoje a média é de 35 moedas por peça (281 por noite), medida em 200 mil sorteios; `tests/night_pool_tests.gd` reprova fora de 33,5 a 36,5. **Item novo ou peso novo refaz essa conta.**
- **Atrás da porta:** na noite que tem gerador, a peça mais valiosa fora ele espera no `locked_spots`, dentro da loja que só o gerador abre (§12.1). Sem gerador, nada nasce ali.
- **Dano:** o host acha a batida com o `FragileHits`, o mesmo das faíscas, e muda a integridade, que já viaja com a posição (§7.5). A conta é de `ItemWorth.wear()`, e o que a rota tornou frágil perde mais (§7.11). Cada computador vê o valor cair, mostra as moedas perdidas no lugar e toca o som com a legenda "Algo quebrou". Na mão e no cesto nada quebra, nem nos 0,6 s depois de alguém soltar com E: a altura das mãos sozinha já passa dos 4 m/s para uma peça pequena. Arremesso e queda valem sempre.

| Item | Moedas | Uso | O que faz | Ruído |
| --- | --- | --- | --- | --- |
| Buzina de caminhão | 40 | F, um toque | Quem está de pé a até 5 m, menos quem a toca, pula de susto na própria tela | 25 m |
| Torradeira amaldiçoada | 70 | F, um toque | Luz por 12 s, também no chão, e o sinal de atordoar por 3 s o que está a até 4 m | 10 m, a cada segundo ligada |
| Extintor arcano | 90 | F, segurar | Empurra quem o segura para onde olha, a 20 m/s², e gasta 15 % do valor por segundo. Vazio, só serve para arremessar | não faz |
| Gerador portátil | 220 | F liga e desliga | Dá energia às portas a até 8 m (§12.1), também no chão | 12 m, a cada segundo ligado |
| Caixa registradora dourada | 260 | nenhum | A gaveta bate a cada 1,6 m andado com ela na mão | 12 m, a cada batida |
| Monitor CRT dourado | 320 | nenhum | 55 kg: pede as duas mãos, a ajuda de um amigo ou o guincho, e inclina a vassoura | não faz |

- **Quem decide o uso:** a tecla vai por `request_hands` (§7.5), e só o host liga e desliga o `ItemUse` (`scenes/objects/loot/item_use.gd`). Se está ligado, viaja com a posição do item, então quem entra no meio da noite vê certo. Luz, espuma, som e gaveta cada computador faz sozinho. Empurrão e susto também: cada computador move só o próprio mago.
- **O item continua ligado fora da mão**, menos o extintor, que para quando alguém o larga, tomba ou sai da sala.
- **Sinais para os inimigos, só no host:** `LootSync.noise_emitted(origin, radius, source_tag)` sai a cada ruído da tabela e a cada quebra (15 m), com o `id` do item em `source_tag`, e segue para o `NoiseSystem` (§5.5). `LootSync.stun_emitted(origin, radius, seconds)` sai uma vez por torrada, e o `EnemySync` o leva aos inimigos pequenos (§7.13).
- **O que é vendido:** o livro e a sucata que estão no `reach` da base, no chão, na mão ou no cesto. O que ficou na ilha não conta, e o livro no balão também não.
- **Balcão (`SaleCounter`):** as duas telas têm o que este computador ouviu do host. Fora da apuração, a de venda mostra a cota, as moedas e a noite, e a de páginas mostra quais vão na próxima noite, com as cargas de cada uma.
- **Página:** a tela mostra quanto a venda perde sem aquela cópia e quanto o livro rende sem ela, antes de alguém confirmar.
- **Duas vezes para valer:** `ConfirmPoint` é um `Interactable` que na primeira vez só troca as palavras e na segunda, em até 5 s, emite `confirmed`. O `PurchasePoint` é um deles com preço: diz quantas moedas faltam ou, na segunda pergunta, quantas sobram e quanto a cota pede.
- **Ninguém sai com a venda aberta:** a vassoura volta ao pouso e o HUD diz por quê (`sale_open`).
- **Carimbos (`NightStamps`):** "Mão de Alface", para quem segurou por último o que mais perdeu moedas em batidas; "Calvo de Guerra", para quem mais perdeu chapéu ou barba; "Passageiro Clandestino", para quem menos usou os controles, com pelo menos 20 s de voo e outro a bordo para comparar. Empate fica com o lugar mais baixo. Sem ninguém, a folha diz "Nada consta".
- **Registro:** a cada venda o host acrescenta uma linha ao registro da economia (§8.1).
- **Vassoura:** todos os computadores trocam o `BroomData` e o `kit` da mesma vassoura quando `broom_id` muda, também depois de abrir um save ou de perder a cota. Quem está a bordo continua no lugar.

`tests/night_sale_check.gd` joga a venda com três jogos no mesmo PC, `tests/dual_use_check.gd` faz o mesmo com os seis itens de uso, e o `tests/expedition_check.gd` fecha a noite depois da viagem.

### 7.11 Mapa Estelar e espelho (M2.10)

Dois nós de `online_world.tscn`: o `RouteChoice` (`scenes/world/route_choice.gd`) e o `Wardrobe` (`scenes/world/wardrobe.gd`).
Só o host sorteia, vende e veste.
Nada abre em tela cheia: tudo está na vila, à vista de todos, e se usa com E ou X.

| RPC | Direção e modo | Parâmetros | Quando | Validação |
| --- | --- | --- | --- | --- |
| `RouteChoice.request_route` | qualquer jogador→host, o host inclusive, `reliable` | nenhum | E ou X no guichê 3: a próxima rota, a Expedição Diária depois da terceira, e a primeira depois dela | A noite está na preparação e o mago de quem enviou está no guichê (com folga para o atraso) |
| `RouteChoice.share_route` | host→cliente, `reliable` | `draw: int` (o sorteio da noite), `picked: int` (0 a 2, ou 3 = Expedição Diária), `day: int` (o dia UTC dela, contado desde 1970) | Noite nova, a cada escolha e quando alguém entra na arena | Só o host pode chamar |
| `Wardrobe.request_cosmetic` | qualquer jogador→host, o host inclusive, `reliable` | `id: StringName` | O segundo E ou X num chapéu ou barba à venda, ou o primeiro num que o grupo já tem | O estande existe, o mago está nele e o grupo tem a peça ou as moedas para ela |
| `Wardrobe.share_looks` | host→cliente, `reliable` | `looks: Dictionary[int, Dictionary]` (por lugar na sala, o `id` em cada `slot`), `changed: int` (o lugar de quem acabou de trocar, -1 = ninguém) | A cada troca e quando alguém entra na arena | Só o host pode chamar |

- **As três rotas:** `RouteChoice.routes_of(draw, cycle)` dá as mesmas em todos os computadores. Os modificadores valem 1 ou 2 de risco, e o risco da rota é a soma: a primeira tem um de 1, a segunda um de 2, a terceira um de cada. Nenhum aparece em duas rotas.
- **Escolha do grupo:** uma só, de quem mexer por último, até a vassoura sair. Sem ninguém mexer, vale a de menor risco.
- **Expedição Diária da A.R.C.A. (M3.11):** a quarta estrela do mapa.
  No mesmo dia UTC, todo grupo do mundo encontra a mesma ilha, as mesmas peças, armadilhas e inimigos nos mesmos lugares, e a mesma rota.
  Tudo sai de `IslandLayout.seed_of_day(day)`, sem servidor e sem salvar nada.
  O risco muda com o dia, de 1 a 3, e os modificadores são sempre os do ciclo 1, para o ciclo do grupo não mudar a rota.
  O dia é o do relógio do host, então um convidado com o relógio errado voa a mesma.
  A noite vale como as outras: as moedas entram na cota, e na noite seguinte o grupo volta às ilhas dele.
  O placar da Steam é outro item, opcional, do M4.
- **Efeitos (M3.4a):** `RouteChoice.tonight` é um `RouteModifierData` com a soma do que os modificadores da rota fazem, igual em todos os computadores e sem RPC próprio: cada um o calcula do mesmo sorteio.
  Vale da saída da vassoura até a noite seguinte; na preparação não muda nada.
  Quem aplica escuta `tonight_changed`, que pode vir repetido, e quem entra no meio recebe tudo com o `share_route`.
  Até ele chegar não há rota nenhuma, mesmo com a vassoura já na viagem.
  O host decide inimigos e peças; preço, ninhos e luz cada computador aplica sozinho.

| Modificador | Risco | O que muda | Quem aplica |
| --- | --- | --- | --- |
| Bandos de Pombos | 1 | Cinco pombos em vez de dois, cada um com o seu ninho | `NightEnemies` (§7.15) |
| Loot Frágil Valioso | 1 | Cada peça vale 1,5 vez, em moedas inteiras, e cada pancada tira o dobro da integridade | `LootItem`; a pancada em `ItemWorth.wear()` |
| Ventania (desde o ciclo 2) | 1 | Toda rajada da travessia sopra 1,5 vez mais forte (`gust_strength_mult`), e três nuvens iguais sopram nas bordas da ilha (`edge_gusts`) | `Crossing` (§4.5) e `EdgeGusts` (`scenes/world/edge_gusts.gd`) |
| Apagão | 2 | Só lanternas e torradeiras iluminam a ilha, e cada mago tem uma lanterna | `Blackout` (`scenes/world/blackout.gd`) |
| Fiscal em patrulha reforçada | 2 | Três Fiscais em vez de um | `NightEnemies` |
| Câmara Fria Aberta (desde o ciclo 2) | 2 | Três peças a mais, um destaque e duas sucatas, nos lugares livres da câmara fria e, se faltar, em outros; três Manequins em vez de um | `LootSync` e `NightEnemies` |

- **Apagão:** na ilha somem o sol, quase todo o céu, a lâmpada da câmara fria, o brilho dos altares, os neons e as vitrines (`Mood.BLACKOUT`, §10).
  Ficam as luzes do grupo `warding_lights`; o farol da vassoura e o sinal do Grimório perdido, que não são da ilha; e o que brilha sem iluminar: cristais, anéis e poças de ácido.
  A Guilda empresta uma lanterna a cada mago (`lent_lantern.tscn`), porque a loja não vende equipamento.
  Ela fica presa ao cinto, então não ocupa as mãos, não cai no tombo e não se perde, e volta para a Guilda no começo da noite seguinte.
  Ela ilumina, mas não atrasa a Sombra de Fenda: não está em `warding_lights`, senão a Sombra não assustaria ninguém nessa rota.
- **Ventania:** é a rajada da travessia, com o mesmo `Gust`, o mesmo `RouteData` e o mesmo aviso de 2 s, visto e ouvido, antes de qualquer força.
  As nuvens da ilha ficam sobre o abismo e sopram para dentro, então o vento nunca joga ninguém da borda.
  A seed da noite escolhe três dos seis `gust_spots`, iguais em todos os computadores.
  Elas sopram uma de cada vez, em rodízio pelo relógio do `TrapSync`: os ventos não se somam, e quem ouve o aviso procura uma nuvem só.
  Uma parede no caminho do vento abriga, e quem move cada coisa é o mesmo das armadilhas (§7.13).
  A vassoura sente a borda como sente a travessia, menos o que o `wind_resistance` segura, e ancorada não sente nada.
  Nenhum controle muda, e nada vira a vassoura.
- **Modificador novo:** um `.tres` em `data/modifiers/`, uma linha em `RouteChoice.MODIFIERS` e, se o efeito é novo, um campo em `RouteModifierData` e a conta dele em `joined()`. Cada risco precisa de dois ou mais já no ciclo 1.
- **Testes:** `RoomCheck` zera os efeitos, porque toda noite tem uma rota sorteada. O teste que trata deles responde `true` em `_has_route_effects()`.
- **Chapéus e barbas:** a compra é do grupo, sai do saldo e quem comprou já sai usando. Depois, cada mago usa o que quiser, e dois podem usar o mesmo. Usar de novo o que está na cabeça devolve o que o mago trouxe.
- **Onde fica guardado:** o que o grupo tem e o que o host usa vão para o save (§8). O que cada convidado usa vai para o mesmo save, no computador do host, pela identidade estável dele (§7): quem cai e volta, ou volta em outra sessão, já entra vestido. No save de outro host ele começa com o que veio com o mago.
- **Peça (`WornPieces`):** fica nos ossos `HatBone` e `BeardBone` e voa no tombo como a do modelo. Vestir pelo espelho traz de volta a que estava no chão. Ao lado dela, E ou X a põe de volta, e a dica na tela diz isso.
- **Espelho (`StandingMirror`):** uma segunda câmera desenha o reflexo só com alguém a menos de 7,5 m e o vidro à vista.

`tests/hub_terminals_check.gd` joga tudo isso com três jogos no mesmo PC, e as regras do sorteio estão em `tests/route_choice_tests.gd`. A Ventania tem o seu, `tests/gale_check.gd`, com dois jogos e um terceiro que entra depois.
`tests/next_session_check.gd` fecha a sala, abre o save de novo e confere quem volta vestido, e `tests/daily_expedition_check.gd` joga a Expedição Diária.

### 7.12 Ilha da noite por seed (M3.1)

A cada noite, os nove módulos do mercado se encaixam de um jeito novo atrás do estacionamento.
Cada computador monta a ilha sozinho e chega à mesma, porque só a seed da sala trafega.

| Peça | Contrato |
| --- | --- |
| `IslandLayout` (`scenes/world/island_layout.gd`) | A conta, sem cena montada. `compute_layout(seed)` devolve a célula de cada módulo, `bfs_reachable_count()` é a BFS e `doors_of(módulo)` lê os `module_connectors` da cena dele |
| `IslandBuilder` (`scenes/world/island_builder.gd`), em `Route/GeneratedModules` | Cria a passarela e os módulos 2 a 10 uma vez, junta as peças de cada um (§10) e, com `arrange(seed)`, os muda de lugar a cada noite. `built_modules` são os nove, sempre na mesma ordem |

- **Seed da noite:** `IslandLayout.seed_of_night(world_seed, nights)`, com o `nights` do `GameManager` (§5.3).
  Quem entra no meio da noite recebe os dois e monta a mesma ilha.
  Na Expedição Diária vale `IslandLayout.seed_of_day(daily)`, igual em qualquer sala (§7.11).
- **Seed que não serve:** se a BFS não chega aos dez módulos, vale o número seguinte.
  De 2.000 números, 1.873 serviram de primeira, 117 no seguinte e 10 no outro.
  Dois números seguidos podem então dar a mesma ilha, mas nem a sala nem a noite seguinte usa um número seguido, porque `seed_of_night` os espalha.
  Entre 3.000 seeds de sala vizinhas e entre noites vizinhas de 999 salas, nenhuma ilha se repetiu.
  Depois de 32 tentativas, que nenhum número precisou, vale o `CANONICAL_LAYOUT`.
- **Grade:** cada módulo ocupa uma célula de 16 × 16 m, com a origem no centro, no chão, e nunca gira.
  Cada conector fica no meio de um lado, e é a posição dele que diz para onde a porta dá.
  Duas portas se ligam quando os conectores ficam no mesmo ponto.
- **Caminho do pouso:** a passarela sai do lado leste do estacionamento, contorna a loja fechada e termina na porta sul da entrada.
  Ela não muda de lugar, e a entrada também não.
- **`reach` da ilha:** a cada noite, `expand_reach_safely()` parte do `reach` do estacionamento e o abre só para `-Z` e `±X`, até cobrir o mercado.
  A `Expedition` dá esse espaço à arena no mesmo instante, senão ela devolveria quem estivesse no mercado novo.
- **Extremidade (GDD §4.2):** o escritório do cofre tem uma porta só, então é sempre um fim de caminho.
- **Porta que sobra** fica aberta para o céu ou para a parede do vizinho.
  Quem cai por ela volta como em qualquer borda (§7.6).
- **Loot e altares (M3.2):** o estacionamento tem dez `loot_spots` e dois altares, e cada módulo de 2 a 10 tem quatro pontos e um altar.
  A noite sorteia as peças entre os 46 pontos, então o grupo precisa entrar no mercado para achar tudo.
  Os altares são doze, três de cada magia. Um dos três do Ímã Caótico é o elevado, no teto das caixas, e só a gangorra leva até ele (§7.14).
  O `+Z` de cada altar dá para o chão livre de onde se copia.
  Um `loot_spots` ou um altar posto em outro módulo entra no sorteio e na contagem sem mudar o gerador.
- **Lugares para o que vem depois:** cada módulo tem dois `trap_spots`, que o `TrapSync` preenche (§7.13), e um ou dois `nest_spots`, onde o `NightEnemies` põe os ninhos (§7.15).
  A câmara fria tem três `mannequin_spots`, e a seed da noite escolhe em qual deles o Manequim espera (§7.15).
  As caixas têm o `seesaw_spots` e o `high_altar_spots`, e o escritório tem o `plate_door_spots`, que o `PuzzleSync` preenche (§7.14).
- **O que se vê é sólido (M3.2 e M3.3):** nos dez módulos, prateleiras, balcões, caixas, tetos e dutos seguram quem pisa neles.
  `tests/solid_as_seen.gd` compara, de cima do teto e de baixo dele, a altura do que é desenhado com a do que é sólido, e reprova diferença de 40 cm ou mais em um pedaço de 50 × 50 cm.
  Ficam de fora o `Dressing`, as copas das árvores e o que flutua sobre os altares.
- **Sempre a pé:** `tests/island_module_tests.gd` anda com a cápsula do mago de uma porta do módulo até as outras, os `loot_spots` e os altares.
  Nada ali pode pedir o Modo Guindaste, que o `DIAGONAL` e o `SPLIT` não têm (§4.4).
- **Testes:** `tests/island_builder_tests.gd` monta 100 seeds, anda de porta em porta e leva a cápsula do pouso até os nove módulos.
  `tests/expedition_check.gd` compara a ilha do host, de um convidado e de quem entra depois.

### 7.13 Armadilhas (M3.9)

O nó `TrapSync` (`scenes/traps/trap_sync.gd`), em `online_world.tscn`, põe uma armadilha em cada `trap_spots` a cada noite.
Sete são minas, e o resto se divide entre ventiladores e esteiras: hoje, com vinte lugares, são 7, 7 e 6.
Um `trap_spots` posto em outro módulo ganha a armadilha dele sem mudar o código.
A ordem sai da seed da noite (§7.12), então todo computador põe a mesma armadilha no mesmo lugar.

| Armadilha | Como avisa | O que faz |
| --- | --- | --- |
| Ventilador (`IndustrialFan`) | Por 1,4 s a lâmpada pisca e as pás aceleram com o zumbido | A cada 7 s sopra por 2,6 s até 6 m à frente, com 18 m/s² na boca e 12 m/s² no fim. Parede no meio abriga |
| Mina de mola (`SpringMine`) | O prato vermelho fica à vista, e desce por 0,15 s antes de disparar | Lança a 9 m/s para cima e 5 m/s para a frente dela. O mago tomba por 1,4 s, perde o chapéu e solta o que carregava. Arma de novo 4 s depois |
| Esteira (`Conveyor`) | O motor zumbe e as setas correm para onde ela leva | Leva a 6,5 m/s, sem parar: quem anda (5,2 m/s) não a vence, e quem corre (8,2 m/s) sobe por ela |

- **Nunca mata:** toda armadilha aponta o `-Z` para o meio do módulo (`TrapSync.into_the_room()`), então nenhuma joga alguém por uma porta que dá para o céu.
- **Quem move o quê:** cada computador move os próprios magos e todo chapéu ou barba solta que mostra, e o host move o resto.
  O vento do ventilador e o das nuvens da Ventania (§7.11) passam pelo mesmo `WindPush.blow()` (`scenes/world/wind_push.gd`), que também pergunta se uma parede abriga.
  Um inimigo também: a mina o derruba e o vento o leva.
  Só o host decide quando a mina dispara. O estado dela vai no `share_places` (§7.5), e o tombo do mago vai como o das magias (§7.2).
- **Pisar na mina por trás:** ela deixa de ser sólida quando o prato desce e volta quase 1 s depois do disparo, para o mago voar por cima dela.
- **Mina fora do lugar:** ela fica onde o Ímã a largou até a noite seguinte. Se cair da ilha, volta para o lugar dela.
- **Som:** o vento e o motor são do próprio nó, em laço. A mola toca em todos com a legenda "Mina de mola".

| RPC (`TrapSync`) | Direção e modo | Parâmetros | Quando | Validação |
| --- | --- | --- | --- | --- |
| `share_beat` | host→cliente, `reliable` | `beat_s: float` (a hora do ciclo dos ventiladores e da travessia, §4.5) | A cada 2 s | Só o host pode chamar |

`tests/traps_check.gd` põe um convidado, uma peça de loot e os chapéus em cada armadilha, com dois jogos no mesmo PC.
`tests/magnet_check.gd` puxa uma mina, `tests/local_training_check.gd` põe P1 e P2 em cada armadilha no treino, e `tests/island_module_tests.gd` confere que há caminho em volta delas e que nenhuma mexe no loot antes de o grupo chegar.

### 7.14 Placas de peso e gangorra (M3.10)

O nó `PuzzleSync` (`scenes/traps/puzzle_sync.gd`), em `online_world.tscn`, põe a porta, a gangorra e o altar elevado nos lugares que a ilha da noite tem para eles (§3).
Ele fica antes do `GrimoireSync`, que precisa achar o altar.
Só o host pesa, conta o tempo e arremessa.

| Peça | Como funciona |
| --- | --- |
| `WeightPlateDoor` | Fecha a única porta do escritório do cofre. Abre com peso nas duas placas de fora ao mesmo tempo. Quando alguém sai de cima, a lâmpada pisca, a porta apita cada vez mais agudo e fecha em 4 s |
| Placa de dentro | É a saída, e abre sozinha com um mago em cima. Ninguém fica preso, nem quem joga só |
| `LaunchSeesaw` | Peso na ponta alta arremessa quem está na baixa até o altar elevado, com o chapéu voando e o que tiver nas mãos. A tábua volta 1,2 s depois, se a ponta alta estiver livre |
| Altar elevado | Um `SpellAltar` como os outros, com o Ímã Caótico (§7.7) |

- **Quanto pesa:** o `WeightPad` soma o que está em cima. Um mago ou um inimigo vale 60 kg, e cada peça vale o peso que faz no cesto (`weight_kg`, §4).
  Com 30 kg ou mais a placa desce: um mago, uma peça de duas mãos ou leves empilhadas até somar isso.
  O que está nas mãos ou no gancho não conta. O gatilho da mina de mola é o mesmo `WeightPad` (§7.13).
- **Dois jogadores bastam:** os dois abrem a porta pelas placas e têm 4 s para passar.
  Loot pesado numa placa libera um deles, e nas duas deixa a porta aberta.
- **Nunca esmaga nem mata:** a folha sobe de novo se há alguém embaixo dela.
  O arremesso é um tombo de 1,4 s com o vento de sempre, e o teto das caixas é largo o bastante para parar em cima dele.
- **O arremesso:** o host calcula, para cada corpo, a velocidade que o leva de onde está até 1,35 m do altar, subindo a 14 m/s.
  O mago tombado perde velocidade no ar e uma caixa não, então cada um tem a sua conta.
  O livro sai das mãos no mesmo instante e chega ao lado de quem voou.
- **Sozinho no treino:** quem está na ponta baixa arremessa uma peça pesada na alta e voa.
- **`Shutter`:** é a folha que sobe e desce, a mesma da `PowerDoor` (§12.1). Cada computador move a dele.
- **Som:** "Placa de peso", "Porta fechando" e "Gangorra" têm legenda (§5.2).

| RPC (`PuzzleSync`) | Direção e modo | Parâmetros | Quando | Validação |
| --- | --- | --- | --- | --- |
| `share_door` | host→cliente, `reliable` | `pressed: int` (um bit por placa que está embaixo, a de dentro é o 3º), `left_s: float` (segundos até fechar) | Uma placa desce ou sobe, a porta fecha ou alguém entra na arena | Só o host pode chamar |
| `share_seesaw` | host→cliente, `reliable` | `is_tipped: bool` (a ponta alta está embaixo) | A tábua vira ou alguém entra na arena | Só o host pode chamar |

`tests/puzzles_check.gd` joga os dois desafios com dois jogos no mesmo PC, em duas noites, e confere quem entra no meio.
`tests/local_training_check.gd` faz o mesmo no treino com um e com dois jogadores.
`tests/island_module_tests.gd` confere, em cada módulo, que há lugar para as placas e que nenhuma armadilha as alcança.

### 7.15 Inimigos (M3.6 a M3.8)

Todo inimigo é uma cena derivada de `base_enemy.tscn` (`BaseEnemy`), com um `EnemyData` próprio.
O host os move, e cada convidado os mostra pelas fotos que recebe, como as caixas (§7.5).
O nó `EnemySync` (`scenes/enemies/enemy_sync.gd`), de `online_world.tscn`, cria, manda e tira todos.
O nó `NightEnemies` (`scenes/enemies/night_enemies.gd`) põe na ilha, a cada noite, dois pombos, um Fiscal e um Manequim, e na saída da vassoura os que a rota acrescenta (§7.11), com `EnemySync.add(kind, place)`, e a Sombra de Fenda quando o relógio da raid zera.
Os lugares saem da seed da ilha (§7.12), então mudam com ela quando o grupo escolhe a Expedição Diária: os pombos em ninhos, o Fiscal ao lado de um altar, o Manequim na câmara fria, e nenhum no estacionamento, onde o grupo pousa.
Todo computador põe os ninhos (`pigeon_nest.tscn`) nos mesmos lugares, e só o host cria os inimigos.

| RPC (`EnemySync`) | Direção e modo | Parâmetros | Quando | Validação |
| --- | --- | --- | --- | --- |
| `share_enemies` | host→cliente, `unreliable`, 30 Hz | `time: float`, `places: Dictionary[int, PackedByteArray]` (o `BodySnapshot` de cada inimigo, pelo número dele; em `flags`, o estado nos 3 bits de baixo, a posição da cena em `EnemySync.KINDS` nos 4 seguintes e, nos 9 de cima, o que só aquele inimigo tem a dizer) | Sempre, para quem está na arena | Só o host pode chamar. Foto mais velha que a última é ignorada |

- **Quem entra e quem sai:** cada mensagem traz todos os inimigos.
  O convidado cria os que não conhece e tira os que faltam, então quem entra no meio da noite não precisa de outra mensagem.
- **Um inimigo novo** é uma cena derivada, um `.tres` e uma linha em `EnemySync.KINDS`, na ordem de `EnemySync.Kind`.
  Ele sobrescreve `_act()` para o que faz em `CHASE` e `ATTACK`, os dois estados em que a base nunca entra, e `_move()` se não anda no chão.
  O que mais os convidados precisam saber dele vai por `_flags()` e volta por `_hear_flags()`.
  A pose é de um `EnemyVisual`, que lê só o estado e a velocidade e desenha o modelo inteiro em uma chamada.
  Quem procura um tipo de inimigo de dentro da cena dele usa um grupo, não o `class_name`: um script que cita a si mesmo, numa cena que outro script carrega com `preload`, prende todos os recursos do jogo ao fechar.

| Estado | O que faz | Sai quando |
| --- | --- | --- |
| `IDLE` | Fica parado | Depois de `idle_s`, para `PATROL` |
| `PATROL` | Vai a `patrol_mps` até um lugar sorteado a até `patrol_m` do seu posto | Chega ou passa de `give_up_s`, para `IDLE` |
| `INVESTIGATE` | Vai até o último ruído que ouviu, mais depressa quanto mais alto, de `patrol_mps` a `hurry_mps` | Igual a `PATROL` |
| `CHASE`, `ATTACK` | De cada inimigo. Neles não ouve nada, a não ser o que cada um diz abaixo | De cada inimigo |
| `STUNNED` | Não anda nem ouve | Acaba o tempo e ele está no chão, para `IDLE` |

**Pombo Mutante** (`variants/pigeon.tscn`, `is_small`). O posto dele é o ninho.

- **O que rouba:** chapéu ou barba solta, e loot com `is_shiny` que algum mago já teve nas mãos naquela noite, parado e à vista a até 14 m.
  O loot em que ninguém tocou fica onde está, senão a ilha estaria saqueada antes de o grupo chegar.
  Nada sai das mãos nem do cesto de ninguém.
- **`CHASE`** é o rasante, e **`ATTACK`** é ter algo nas garras: leva para o ninho e fica sentado em cima.
- **Solta o que tem** com Empurrão ou Levitação, com algo arremessado nele a mais de 4 m/s, com a torrada, com a Buzina Arcana (e foge dela) e com a galinha de corda (e vai até ela).
  Quem sobe até o ninho pega a peça com a mesma tecla de sempre.
  Depois disso ele não rouba nada por 6 s, ou 10 s com a buzina.
- **Nas garras, em rede:** o loot vai com as caixas (§7.5).
  Cada computador tem a sua cópia do chapéu solto, então os `flags` do pombo dizem só de quem é a peça (1 e 2 são o chapéu e a barba do primeiro mago, 3 e 4 os do segundo), e cada computador prende a sua.
- **Por onde voa:** `EnemySync/Air` (`FlightPath`) é um segundo mapa de navegação, com 3,4 m livres de altura, e o pombo voa a 2 m do chão dele.
  Ele sobe ou desce só nas duas pontas do caminho, e vai direto quando nada atrapalha.
- **Ninhos:** só os `nest_spots` a até 3 m do chão, seis em cada ilha, porque os outros ficam nos telhados, aonde nem o Empurrão nem a escalada chegam.

**Fiscal da Guilda** (`variants/inspector.tscn`).

- **Quem ele persegue:** quem está à vista dele, a até 14 m e num cone de 120°, com o Grimório ou com uma peça de 60 moedas ou mais nas mãos.
  Sentado na vassoura ninguém é perseguido.
- **`CHASE`:** corre a 5,8 m/s, mais do que quem anda (5,2) e menos do que quem corre (8,2).
  Desiste 3 s depois de perder alguém de vista, ou quando a pessoa solta o que tinha, e vai olhar onde a viu.
- **`ATTACK`:** ergue o carimbo por 0,55 s. Quem ainda está a até 2,1 m com aquilo nas mãos tomba, e o que segurava voa.
  Depois ele preenche o formulário por 6 s e não persegue ninguém.
- **Ruído:** vai atrás de qualquer um, como todo inimigo, menos durante a perseguição. Só a galinha de corda o tira dela.

**Manequim de Vitrine** (`variants/mannequin.tscn`).

- **O que o congela:** os olhos de um mago, qualquer um, pela conta de `HeadSight.sees()`: a até 35 m, dentro de um cone de 100° para onde a cabeça aponta e sem nada opaco no caminho.
  Basta ver os pés, o meio ou a cabeça dele.
  A câmera não entra na conta, então olhar para ele com as costas viradas não adianta.
  Quem está no chão, caído ou fora do jogo não vê nada.
  Parado assim, nem o vento de um ventilador o leva.
- **Sem ninguém olhando**, ele vai a 7 m/s para trás de quem estiver a pé mais perto do posto dele, até 14 m.
  Um mago correndo faz 8,2 m/s e escapa. O barulho não o atrai.
- **Agarre:** a 1,2 m ele segura o mago por 0,7 s e o arremessa a 6,5 m/s para a frente e 5,5 m/s para cima, num tombo de 1,4 s sem o chapéu.
  Quem está preso não se solta virando para ele: só o olhar de um amigo o faz largar.
  Se à frente não há chão, ele joga para o lado do posto, então ninguém cai da ilha.
- **Andar de costas:** quem já vê um manequim e mantém a câmera nele anda sem tirar os olhos dele, para qualquer lado.
  Correr vira o mago para onde ele corre, e aí o manequim se solta.
- **Corpo:** só muda de pose quando anda, um passo seco a cada 85 cm, e para no meio dele.
  Cada computador faz a pose e o som pelo caminho que vê.

**Sombra de Fenda** (`variants/rift_shadow.tscn`).

- **Quando:** em `storm_expired` (§5.3), no módulo mais longe do mago mais perto dele. Vem uma por noite.
- **Caminho:** vai em linha reta atrás de quem estiver a pé mais perto, através de parede, prateleira e piso.
  Começa a 2,2 m/s e chega a 6 m/s em 90 s, então primeiro se foge andando e no fim só correndo.
- **Luz:** a luz de uma lanterna ou de uma Torradeira Amaldiçoada acesa (`warding_lights`), até onde ela ilumina, deixa a Sombra a um quinto da velocidade. Nada a para.
  O estado `STUNNED` dela é esse, e nos outros computadores ele a encolhe e a faz tremer.
- **Quem ela pega** cai ao lado da vassoura, sem o chapéu e sem o que carregava, e ela espera 4 s antes de ir atrás do próximo.
  Quem está a bordo ela não toca: decolar é a saída.
- **Magias e armadilhas** não a tocam, e ela não ouve nada.

- **Atordoar:** `stun(seconds)`, `knock_over(launch)` e `float_up(speed, seconds)`, só no host.
  De dois tempos vale o mais longo.
  A torrada só pega quem tem `is_small`.
- **Chão:** no primeiro inimigo de cada noite, `EnemySync/Ground` (`NavigationRegion3D`) calcula no host por onde se anda na ilha, em uns 35 ms, a partir das colisões das layers 1 e 7 no grupo `enemy_ground`.
  O caminho fica a 50 cm de toda borda e de toda parede: com 1 m, os corredores de 1,5 m entre as prateleiras e três altares ficavam fora do alcance.
  Ele sobe degraus de até 7,5 cm (`agent_max_climb`), como o da rampa da doca: o pé redondo do inimigo não passa de uns 11 cm.
  Para medir isso, o `cell_height` dele e o do mapa (`navigation/3d/default_cell_height`, no `project.godot`) são de 2,5 cm, e os dois mudam juntos.
  Ventiladores, esteiras, minas e a gangorra ele contorna.
  A esteira tem um `NavigationObstacle3D` com 40 cm de folga em cada ponta, porque ela empurra de volta quem encosta na rampa.
  A mina é um corpo solto, que o cálculo não vê: quem a tira do caminho é o `NoWayForEnemies` dela, um `NavigationObstacle3D` com 65 cm para cada lado.
  Com ele ou sem ele, há noites em que um ventilador ou uma esteira fecha uma sala para quem anda.
  A porta das placas (§7.14) conta como fechada a noite toda, então nenhum inimigo entra no escritório do cofre.
  O inimigo vira a 40 cm de cada canto, porque com o 1 m padrão do `NavigationAgent3D` ele cortava a quina da passarela pelo vazio.
- **O que se move não está nesse caminho:** loot, caixas e carrinhos ele empurra para a frente, e um mago ele contorna.
  O que ele empurra não quebra, senão o barulho chamaria de volta quem o fez.
  Inimigos atravessam uns aos outros, senão dois que se cruzam em uma porta ficam presos nela.
- **Armadilhas:** a mina o arremessa e o derruba, e o vento o leva (`push`, de cada tique, como o de um mago).
  Ele pesa 60 kg nas placas e na gangorra, que o arremessa.
  No teto das caixas ele não acha caminho para descer.
- **Queda:** abaixo da altura em que tudo volta, ele reaparece no posto.
- **Fim da noite:** todos somem quando o grupo volta para a base. Nenhum segue a vassoura.
- **Treino no mesmo PC (§12.1):** é um host sem convidados, então ruído e inimigos funcionam igual, com um ou com dois jogadores.

`tests/enemy_sync_check.gd` joga com três jogos no mesmo PC, `tests/noise_check.gd` manda um inimigo ao altar de cada sala de três noites, com as armadilhas no lugar, e `tests/local_training_check.gd` põe um no treino, sozinho e em dupla.
`tests/pigeon_check.gd` e `tests/inspector_check.gd` conferem o que cada um faz e tudo o que se pode contra ele, `tests/mannequin_check.gd` e `tests/rift_shadow_check.gd` jogam essas duas criaturas com dois jogos, e `tests/night_enemies_check.gd` joga em rede com os que a noite põe na ilha.
Nos outros testes as noites não têm inimigos (`RoomCheck._has_night_enemies()`), senão eles roubariam os chapéus, e carimbariam e arremessariam os magos, de quem testa outra coisa.

### 7.16 Rádio Fenda FM e post-its do Barnabé (M3.11)

Duas coisas do GDD §1.2.1 que contam o jogo sem abrir tela nenhuma.
Nada delas trafega: cada computador as tira do que já sabe.

- **`RadioFenda`** (`scenes/world/radio_fenda.gd`), de `online_world.tscn`, fala pelos dois `radios` (§3), um na Ilha-Base e um no estacionamento.
  Perto deles, a até 12 m, a música do jogo toca devagar e desafinada, como em elevador.
- **A placa de cada rádio** mostra o último aviso: em casa, um dos cinco recados da A.R.C.A., um por noite, ou o da Expedição Diária quando o grupo a escolhe; na viagem, os modificadores da rota; no fim, o fechamento.
- **Anúncios:** na saída da vassoura, o `announcement` de cada modificador da rota (§4), um a cada 6 s; e, com 60 s de tempestade pela frente, o fechamento da loja.
  O fechamento passa na frente, e o que faltava da rota vem depois dele. Voltar para casa cala o resto.
  Cada um toca o ding-dong e a voz de alto-falante para todos, onde estiverem, e vira legenda sem seta (§7.8).
  Quem entra no meio da viagem ouve os da rota ao chegar, só depois de o host contar qual é, e no último minuto encontra o fechamento já na placa.
- **Modificador novo** precisa do seu `announcement`, em duas linhas curtas.
- **`PostIt`** (`scenes/world/post_it.tscn`): um papel na parede com `words`, assinado pelo Barnabé, Turma 42.
  Há três: em cima da balança da venda (o livro com três magias do mesmo tema), na câmara fria (o Manequim) e nos caixas (a gangorra).
  O que já estava no estacionamento é do módulo.
- **Custo:** papel e letras somem a 12 m, e as letras das placas a 35 m.

`tests/radio_check.gd` confere as placas, os anúncios e as legendas.

## 8. Save e Persistência

- Um save local por instalação em `user://save.json`, escrito só pelo host/dono da progressão do grupo; clientes não escrevem economia.
- Schema mínimo versionado: `{ "version": 2, "balance": int, "cycle": int, "night": int, "quota_target": int, "torn_pages": { "<spell_id>": int }, "equipped_pages": [String], "broom_id": String, "cosmetics_unlocked": [String], "cosmetics_equipped": { "hat": String, "beard": String }, "cosmetics_of_guests": { "<identidade estável>": { "hat": String, "beard": String } } }`. As configurações ficam fora dele, em `user://settings.cfg` (abaixo).
- Escrita atômica: gravar em `save.json.tmp`, ler de volta e conferir, mover o save atual para `save.json.bak` e só então renomear o novo. Se o jogo morrer em qualquer ponto, o save ou o backup está inteiro. Save corrompido/ilegível → carrega o backup; sem backup → começa novo sem travar o boot e registra o ocorrido no log.
- **O que é ilegível (M2.2):** JSON quebrado, campo que falta ou tem outro tipo, noite fora de 1 a 3, ou `version` que este jogo não conhece, como a de um jogo mais novo. O arquivo ilegível não é apagado: o próximo save o move para `save.json.unread`, e o backup bom continua sendo o backup.
- **Versão 2 (M3.11):** entrou `cosmetics_of_guests`, o que cada convidado usa.
  O save da versão 1 abre inteiro, com todos os convidados vestidos como vieram, e o arquivo só passa para a versão 2 na próxima gravação, que deixa o antigo como backup.
  Um jogo mais antigo não lê a versão 2: ele abre o backup, se ainda for da versão 1, ou começa do zero.
  A identidade no save é a estável do §7, a mesma que os outros clientes recebem. A credencial que a prova não vai para o save.
- **Limite (M2.2):** o Godot não tem como mandar o disco gravar na hora. Uma queda de energia logo depois de salvar pode estragar o arquivo mais novo, e aí vale o backup.
- **Fechar no meio da noite:** o save guarda a noite, não a fase. Ao voltar, o grupo está em casa antes daquela noite, com as moedas que tinha ao fechar, como já acontece ao sair da sala (§5.3).
- Mudança de schema incrementa `version` e traz migração em `SaveFile`, testada com um arquivo de verdade da versão anterior (`tests/save_file_tests.gd`), no mesmo PR.
- Game over do save (cota não paga, GDD §2.1): zera ciclo/saldo/upgrades conforme o GDD, **mantém** cosméticos desbloqueados e páginas arrancadas (§4.4). `balance` pode ser negativo: é a dívida de um resgate.
- Configurações (volume, preset gráfico, sensibilidade) vivem em `user://settings.cfg`, separadas do save de progressão. Hoje ele tem a seção `[voice]` (M1.5): `push_to_talk` (bool), `input_device` e `output_device` (nome do aparelho; `Default` segue o do sistema). Aparelho salvo que não está ligado não é esquecido: o jogo usa o do sistema até ele voltar. A seção `[volumes]` (M1.7) guarda o volume de cada amigo, de 0 a 2, com a identidade estável (§7) como chave; quem está em 1 não aparece nela. A seção `[accessibility]` (M2.7d) tem `camera_shake` (bool, padrão `true`): `false` desliga todo tremor da câmera, e a abertura do FOV no turbo continua. O jogo lê ao entrar na partida; até o painel do M4.6 existir, ela só muda à mão no arquivo. Todos leem o arquivo por `SettingsFile`, e quem grava uma seção preserva as outras. Remapeamento de teclas pelo jogador é pós-MVP (§2.4) — não prometer no painel do M4.6.
- `user://identity.key` (M1.7) é quem o jogador é na rede local (§7). Apagar o arquivo faz dele outra pessoa para os amigos; copiá-lo para outro PC deixa os dois com a mesma identidade.
- **Save mora no host (decisão aprovada, 24/12/2026):** o progresso do grupo fica no computador de quem abre a sala, e o MVP não tem ferramenta para levá-lo a outro. Se o grupo trocar de host, ele joga com o save do novo host. Os grupos precisam saber disso antes do gate de diversão, não descobrir jogando.

### 8.1 Registro da economia (M3.11)

`user://economy_log.csv` guarda quanto cada noite vendida rendeu, para recalibrar a cota (GDD §6.2).
Quem escreve é o `EconomyLog` (`scenes/world/economy_log.gd`), chamado pela `NightSale` do host.
**O jogo não envia o arquivo a lugar nenhum e não o lê.**
Ele também não diz quem jogou: nem nome, nem identidade, nem endereço.

Uma linha por noite vendida, colunas separadas por `;`, na ordem de `EconomyLog.COLUMNS`:

| Coluna | O que é |
| --- | --- |
| `day_utc` | A data, `AAAA-MM-DD` em UTC |
| `version` | A versão do jogo, porque preço e loot mudam entre versões |
| `room` | A seed da sala: junta as noites de um grupo enquanto a sala existe |
| `players` | 2, 3 ou 4: quantos estavam na sala quando a vassoura saiu, até quem ainda carregava a partida, como na conta da cota. Quem caiu no caminho conta, porque a cota não baixa por isso |
| `cycle`, `night` | O ciclo e a noite, de 1 a 3 |
| `route` | Os `id` dos modificadores da rota, com `+` entre eles |
| `daily` | 1 na Expedição Diária |
| `copies`, `torn` | Quantas magias o livro vendido tinha, e 1 se o grupo guardou uma página |
| `book_coins`, `loot_coins`, `income` | O que o livro rendeu, o que o loot rendeu e a soma |
| `balance` | O saldo logo depois da venda, antes de a cota ser cobrada |
| `fee`, `quota` | A Taxa de Vistoria e a cota do ciclo |
| `outcome` | `night`, ou na terceira noite `quota_paid` ou `quota_missed` |
| `balloon_chests` | Quantos baús-balão havia quando a vassoura saiu. Zero até o M2.11: as noites com eles rendem mais e não se misturam com as outras |

- **Só jogo de verdade:** o treino no mesmo PC não grava, e um script de `SceneTree` só grava se escolher outro `EconomyLog.path`.
- **Disco recusou:** a venda segue e o log do jogo ganha um aviso. Se o disco enche no meio da linha, o pedaço dela sai do arquivo, para não estragar a da noite seguinte.
  Um arquivo que ficou vazio ganha o cabeçalho na próxima noite.
- **Como usar:** a meta é 65 a 75% dos grupos pagarem o Ciclo 1, contada separada para 2, 3 e 4 jogadores.
  Uma linha com `cycle` 1 e `night` 3 é uma tentativa, não um grupo: quem não paga volta ao Ciclo 1 e deixa outra.
  O arquivo também não diz quem é o grupo, e `room` muda a cada sala.
  Por isso cada grupo do playtest conta uma vez só, pela primeira dessas linhas que ele deixou, achada com as anotações das sessões; o percentual é a parte dos grupos em que ela diz `quota_paid`.
  Só se declara um percentual com 20 grupos ou mais (`docs/PROGRESS.md`, "Gates mensuráveis"); antes disso, só a contagem crua.

`tests/economy_log_check.gd` confere as linhas de vendas de verdade com 2, 3 e 4 jogadores.

## 9. Addons e Dependências Externas

Política completa e registro vivo em [`docs/DEPENDENCIES.md`](DEPENDENCIES.md). Resumo obrigatório:

- **Nenhum addon entra sem registro** em `docs/DEPENDENCIES.md` no mesmo PR: nome, versão exata pinada, origem/URL, licença, motivo e plano de remoção.
- Addons são **vendorizados** em `addons/<nome>/` com a licença original preservada; proibido baixar dependência em tempo de build ou depender de AssetLib sem pin. A única coisa que a build baixa é o próprio Godot, com o SHA-512 conferido (`tools/build/fetch_godot.sh`).
- Vendorizados: two-voip (voz, M1.5) e GodotSteam (P2P/relay, M1.6). **VoIP espacial é inegociável (GDD v3.2 §0.2):** se a implementação falhar em rede real, troca-se a implementação dentro do orçamento reestimado do M1 (4–7 sem) — nunca se corta o recurso nem se assume Discord. Cortar inimigo dependente de microfone continua válido; cortar o VoIP, não. Não se empilham duas libs de voz ativas: a reprovada sai do repo no mesmo PR que registra a decisão em `docs/DEPENDENCIES.md`.
- CI não checa tipagem de código de terceiros em `addons/`, mas o import do projeto com o addon presente precisa passar headless.
- Assets de terceiros (modelos, áudio, fontes) seguem a mesma regra: origem e licença registradas; sem licença clara, não entra.

## 10. Pipeline de Assets

Guia visual e checklist completo Blender → `.glb` em [`docs/ART_DIRECTION.md`](ART_DIRECTION.md) (*Stylized Toy PBR* inspirado em *RV There Yet? × YAPYAP*, sem *toon outline* preto global).

- **Unidades/escala:** 1 unidade = 1 metro; mago com ~1,6 m de altura (toy, cabeça grande); pivô na base do objeto (chão), frente em `-Z`.
- **Modelos:** GLB em `assets/models/`, nome `snake_case` por categoria (`prop_crate.glb`, `module_shelf_a.glb`); silhuetas gordinhas, bordas chanfradas, smooth shading; sem texturas fotográficas nem UV complexo (palette atlas / triplanar, GDD §7).
- **Esqueleto unificado dos magos (15–18 ossos, `BoneAttachment3D`):** sockets fixos `HatBone`, `BeardBone`, `HandR`, `HandL`, `HeadBone` (alinhado ao `HeadAnchor` de LOS do Manequim).
- **Orçamento:** props ≤5k triângulos, módulo de ilha ≤60k, personagem ≤20k; texturas ≤1024² (atlas), materiais foscos `roughness` 0.70–0.92, `metallic` ~0; **≤2 luzes dinâmicas com sombra por módulo**, **≤700 draw calls/vista**, **≤1,5 GB VRAM** (1080p Preset Médio).
- **Áudio:** até o passe final (M4.7), todo SFX é receita sintetizada em `data/audio/sfx_bank.tres` (§5.2), sem arquivo de áudio. Arquivo que entrar vai em OGG para `assets/audio/` (`sfx_*`, `amb_*`), normalizado a −16 LUFS integrado para SFX de gameplay. Sons importantes têm legenda (acessibilidade, GDD §7).
- **Audio Bus Layout (`assets/audio/default_bus_layout.tres`):** `Master` ← `SFX`, `Ambience`, `Music`, `Voice`, `UI`, com um limitador no `Master` (teto de −1 dBFS) e, antes dele, o `AudioEffectPanner` de que o corte de eco precisa (§7.4). Registrado em `project.godot` (`[audio] buses/default_bus_layout`) e definido só ali.
- **Paleta (M2.7a):** as cores do cenário vêm de `assets/materials/palette_atlas.png`, e um tom é um ponto UV dele (tabela na [`docs/ART_DIRECTION.md`](ART_DIRECTION.md) §2). O mesmo ponto vale nos três usos:
  - **`toy_matte_base.tres`**, o material base: `uv1_scale` 0 e o ponto em `uv1_offset`. Outra cor é outro material com outro ponto. Num GLB com UVs próprias sobre o atlas, `uv1_scale` 1 e `uv1_offset` 0, com cada ilha de UV dentro de meia faixa (16 px de altura) centrada no ponto.
  - **`triplanar_noise.tres`**, para superfícies grandes sem desenho: o mesmo ponto, mais a mancha sutil de `toy_noise.tres` (`FastNoiseLite`) em projeção triplanar de mundo.
  - **`triplanar_palette.tres`** (M3.2), a mesma mancha para um GLB que já traz as UVs dele sobre o atlas: pisos, paredes e tetos dos módulos 2 a 10, em `surface_material_override` na cena.
  - **Shaders de cenário:** `#include "toy.gdshaderinc"` e `palette(ponto)`, com os pontos em parâmetros `*_tone` no `.tres`.
  - `tests/palette_tests.gd` reprova um ponto fora da faixa chapada até o 3º mipmap (o pior caso a 25 m em 1080p) e `roughness` fora de 0,70–0,92 nos materiais foscos.
- **Materiais especiais (M2.7b):** os três leem a cor do atlas pelo mesmo ponto da paleta e continuam legíveis no preset baixo, sem glow.
  - **`emissive_arcane.tres`** (runas, altares, cristais): fosco, serve em qualquer malha, sem UV própria. A luz é o tom do atlas vezes um violeta, porque o AgX desbota o tom puro até quase branco.
  - **`glass_stylized.tres`** (vitrine, garrafa, tela de CRT): serve em qualquer malha, sem UV própria. Não projeta sombra. Deixe 1 cm entre o vidro e a peça em que ele encosta, senão as duas faces piscam.
  - **`acid_puddle.tres`** (poças): só em `PlaneMesh`, de qualquer tamanho, 1 cm acima do piso. O contorno vem da posição no mundo, então cada poça sai diferente com o mesmo material. É só visual: o dano e a colisão são de quem usa.
  - Vidro e ácido brilham (`roughness` 0,25). São as exceções à faixa fosca de 0,70–0,92.
- **Luz sem malha de luz (M2.4):** `glow_arcane.tres` (o feixe do altar, somado ao fundo) e `glow_beacon.tres` (o farol do Grimório, misturado, senão o céu claro o apaga). Só em `CylinderMesh` sem tampas: some no topo. Nenhum dos dois é iluminado, projeta sombra ou depende do glow.
- **Peças juntas na carga (`MeshMerge`, M2.7e):** cada peça solta custa uma draw call, e até mais quatro na sombra do sol.
  `MeshMerge.merge(raiz, exceto, alcance, limite)` troca as peças paradas por uma malha para todas as cores lisas, uma para cada outro material e mais uma, só de sombra, para todas. Com `alcance`, em metros, elas somem de mais longe que isso. `limite` é o máximo de triângulos de cada malha desenhada: a vassoura e o pátio de treino usam 5 mil, o orçamento de um prop. A ilha fica sem limite, porque cada malha a mais custa chamadas.
  - **Cor lisa (M2.12)** é um material que só muda `albedo_color`, `roughness` e `metallic`. As três vão nos pontos da malha, e quem as desenha é o `plain_paint.tres`, com o mesmo resultado na tela. Outra textura, outra emissão ou transparência deixam o material com uma malha só dele, então prefira cor lisa em peça nova.
  - **Modelo pintado com a paleta (M3.1)** entra na mesma malha: a textura do GLB tem de ser igual ao `palette_atlas.png`, e a emissão, se houver, no próprio tom e de até 4. Assim quase todos os modelos do mercado custam uma chamada por módulo. `PlainPaint` (`scenes/world/plain_paint.gd`) decide o que serve.
  - **Sem energia (M3.4a):** `power`, por instância no `plain_paint.gdshader`, apaga o que brilha numa malha junta, de 1 (acesa) a 0. Os quatro materiais do estacionamento que brilham em outro tom ficam em malhas próprias, e o `Blackout` as esconde (`WIRED`). Material novo de luminoso entra nessa lista.
  - A cena continua editada peça por peça. Colisores, `Marker3D` e `module_connectors` não mudam.
  - Ficam de fora, com tudo o que têm dentro: nó com script, `Area3D`, corpo que não é `StaticBody3D`, nó invisível e o que vier em `exceto`. Peça com ossos ou com `ShaderMaterial` também, porque vários shaders leem a posição dela. A exceção é o `glass_stylized.tres` (M3.2), que só lê para onde a face aponta: os vidros de um módulo viram uma malha.
  - Vidro junto some a mais de 120 m (`GLASS_SHOW_M`), quando não há outro `alcance`. Da Ilha-Base, a 330 m, ninguém o distingue, e ele custaria uma chamada por módulo. As poças de ácido e os altares somem a 90 m, e a sombra de um altar a 30 m.
  - Peça que um script ou um `RemoteTransform3D` move, esconde ou troca de material tem de estar em `exceto`, senão deixa de existir.
  - `BoxMesh` sai com as quinas arredondadas em 16 % do lado menor, até 5 cm. Caixa com mais de 12 m, ou com quina de menos de 8 mm, fica como está.
  - **Modelo com ossos (M3.7):** `MeshMerge.merge_bent(esqueleto, alcance)` junta as peças de um `Skeleton3D` em uma malha que ainda dobra e faz a própria sombra. Serve se todas usam os mesmos ossos e só têm cor lisa ou da paleta. O `EnemyVisual` o chama em todo inimigo: o pombo tinha 4, o Fiscal 10 e o Manequim 8, e cada um custa uma chamada.
  - **Wizard shadows:** `WizardVisual` keeps the original atlas surfaces for the four player colors.
    `MeshMerge.add_bent` joins the nine shadow surfaces of the robe, belt bag, arms, hands, legs and boots into one `BodyShadow` under `Skeleton3D`.
    The wizards share the mesh, not the pose.
    The head keeps its blend shapes and the hat and beard cast independently so their shadows leave with them.
    `tests/mesh_bend_tests.gd` checks the shadow against the running wizard's vertices.
    For the home pad measurement, use seed 77, four dressed wizards, all four carts, all 13 pieces from the open cold room route and, since M2.11, the two balloon chests.
    At 1080p Medium, sweep the camera from `(0, 2.6, 12)` in 45° steps and include the headings between −45° and 0°.
    Count the whole frame, including shadows and the HUD, with `Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME` in Forward+, not the headless surface count.
  - Já chamam: `Haven` (Ilha-Base e estacionamento), `IslandBuilder` (os outros nove módulos), `GreyboxArena`, `Route`, `Broom`, `Winch`, `Phone`, `graphics_preset.gd` e, desde o M2.6, `LootItem`, `BroomData.make_kit()`, `BroomStand`, `SaleCounter` e `CrtScreen`, desde o M2.12 as partes que se mexem nos itens de uso e a `PowerDoor`, desde o M3.1 `SharedCrate`, `StarMap` e os assentos da vassoura (`BroomCrew.place_seats()`), desde o M3.9 as três armadilhas e desde o M3.10 a porta das placas e a gangorra. Módulo novo não precisa de nada.
  - Conte as draw calls com quatro magos na cena e a carga da noite em casa. No M3.9 a vista mais pesada deu 668 na Ilha-Base, com os quatro carrinhos em casa, e 577 na ilha gerada, com os sete ventiladores soprando (limite 700), contadas num PC sem placa de vídeo. Com a porta das placas e a gangorra do M3.10, 668 e 557, na seed 77. No M3.7, com os dois pombos e o Fiscal à vista, 656 e 569, na seed 7. No M3.8, com o Manequim e a Sombra também à vista, 672 na ilha, na seed 77. No M3.4a, na seed 77, 699 na ilha com os dez inimigos da pior rota lado a lado. Em casa, com os quatro carrinhos ao lado do loot, a conta já dava 754 antes dele, acima do limite, e deu 748 num Apagão e 760 com as 13 peças da Câmara Fria Aberta. No M3.4b, na seed 77, 665 em casa, com ou sem a Ventania, e na ilha 594 na pior rota (eram 603) e 595 na pior com a Ventania, porque as nuvens das rajadas não fazem mais sombra. `tests/mesh_merge_tests.gd` confere os colisores, os marcadores e o que fica de fora.
- **Chão e folhas das ilhas (M2.7e):** `island_grass`, `island_leaf`, `island_leaf_light`, `island_rock`, `island_rock_deep` e `island_asphalt` levam a mancha de `ground_noise.tres` em projeção triplanar de mundo.
- **Clima e preset (`scenes/main/graphics_preset.gd`):** a cena que usa o script tem `WorldEnvironment` e `Sun` como filhos diretos e troca as duas coisas em separado.
  - `mood` (`Mood.WARM`, `Mood.MARKET`, `Mood.BLACKOUT` ou `Mood.COLD`; `-- --mood=market`, `blackout` ou `cold`) escolhe o `Environment`: `base_world_env.tres`, `market_env.tres`, `blackout_env.tres` ou `cold_storage_env.tres`. No Mercadinho o sol é 1,35 vez mais forte e a sombra mais escura; no Apagão (§7.11) e no frio o sol apaga.
  - `blend_market(quanto, clima)` (M2.7e) mistura a luz da base (0) com a do Mercadinho (1), aceso ou no Apagão. Só para cena com `open_sky`. Tudo o que muda está em `MARKET_CHANGES`; `tests/graphics_preset_tests.gd` reprova outra diferença entre os arquivos.
  - **Câmara fria (M3.3):** quando a câmera de quem joga está dentro de um nó do grupo `cold_rooms`, o `MarketLight` põe a cena em `Mood.COLD`, e na saída volta à luz do Mercadinho. O corte acontece no vão da porta, e a imagem começa escura e clareia em 0,7 s (`dim()`). O sinal `cold_changed` cala a música (§5).
  - `preset` (`Preset.MEDIUM` ou `Preset.LOW`; `-- --preset=low`) vale em todos os climas. O baixo é calculado do próprio clima, sem arquivo à parte: desliga SSAO, fog volumétrica, glow e a fog comum. No frio a fog comum fica, senão quem usa o preset baixo enxergaria mais longe na câmara fria.
  - `open_sky` (M2.3) troca o céu e a fog pelos das ilhas no ar, no menu e na partida em rede; `haze` é a densidade dessa fog. O céu é `assets/environments/open_sky.tres`: sol, nuvens e o mar de nuvens. Ele não lê `TIME`, senão a luz ambiente seria refeita a cada quadro.
- **Import:** arquivos `*.import` e `*.uid` sempre versionados; binários (png/glb/gltf/wav/ogg) via Git LFS (`.gitattributes`). Exceção: `char_wizard.glb` e `char_wizard_atlas_1024_p1.png` (decisão do Matheus, PR #20), `tests/voice_sample.wav` e `tests/room_typing.wav` são arquivos comuns, nomeados no `.gitattributes`.
- Greybox usa primitivas do Godot com o material base toy; arte final substitui mantendo colisão, layers e conectores idênticos.
- **Squash & stretch (M2.7d):** só o `WizardModel` muda de escala, no salto, no pouso e, de leve, a cada passo (`SquashStretch`).
  A cápsula e o `VisualRoot`, que leva os raios da escalada, ficam sempre em escala 1.
  Colisor ou raio novo não pode ficar dentro do modelo.
- **Mago (M0.5, antecipação do M4.1a/b):** modelo em `assets/models/char_wizard.glb` (2,02 m com chapéu, pivô na base, frente `-Z`, cápsula de colisão r=0,35 h=1,6 mantida — chapéu fora da colisão). Animações são procedurais em código (`WizardAnimations`/`WizardAnimationsExtra` → `AnimationLibrary` no `AnimationPlayer` do `VisualRoot`, blends por transição): nomes travados `idle`, `walk`, `run`, `crouch_idle`, `crouch_walk`, `jump`, `fall`, `carry_light_idle`, `carry_light_walk`, `carry_heavy_idle`, `carry_heavy_walk`, `tumble`, `pickup`, `land`, `land_hard`, `sit_idle`, `RESET`. Sobre a pose base roda a **camada de vida** (passe de 23/12/2026): três `SkeletonModifier3D` aditivos filhos do `Skeleton3D` — `WizardBreathModifier` (respiração/sway/troca de peso/cabeça), `WizardSecondaryModifier` (springs subamortecidos de `HatBone`/`BeardBone` + inclinação do corpo na largada, na freada e na curva, bem menor com algo nas mãos ou na vassoura) e `WizardArmModifier` (cotovelo vivo, lag/follow-through, tremor no pesado) — criados/alimentados por `WizardLifeRig` com velocidade/yaw reais do corpo e tuning em `data/animation/wizard_life.tres` (`WizardLifeData`). A aceleração que move as molas (`WizardFeedAccel`) sai de cada alimentação e do tempo desde a anterior, nunca do quadro desenhado: assim o balanço é o mesmo a 60, 120 e 144 fps. Estado é escolhido por `WizardAnimator.update_locomotion(..., seated = false)` (tombo > recolher > sentado > pouso > ar > agachar > carregar > locomoção); variantes de cor P1–P4 via `WizardPlayer.set_color_variant(0..3)` (palette shader, bullet abaixo). Se o GLB não carregar, `WizardVisual` monta o greybox do M0.2; o CI reprova a ausência do modelo.
- **Jeito de andar do mago (M4.1b, issue #81):** o quadril tomba para cima do pé que está no chão, e esse pé anda para trás na velocidade do passo.
  Pose nova de braço passa por `WizardAnimationsExtra.arms()` e `elbow()`, que dobram o cotovelo no eixo em que o braço deste modelo dobra.
  Com algo nas mãos os ombros ficam nivelados: só o quadril ginga, senão a caixa sai das mãos.
- **Palette shader das variantes (`WizardPalette` + `assets/materials/wizard_variant.gdshader`):** um atlas único (P1) e variantes na GPU, sem textura nova nem hue-swap em CPU. `WizardPalette.variant_material(base, variant)` devolve `ShaderMaterial` cacheado por `path|variant|roughness|metallic` (P1 retorna `null` = material original; base sem atlas é `push_error` ruidoso, nunca variante silenciosa idêntica ao P1). Uniforms do shader: `albedo_texture` (`source_color`), `hue_delta`, `saturation_scale`, `value_scale`, `roughness_value`, `metallic_value`; a máscara suave isola a faixa teal do manto/hat (`SOURCE_HUE=0.547` no shader e em `WizardPalette.SOURCE_HUE`, distância de matiz + saturação mínima) e o remapeio roda em sRGB aproximado. Variantes: P1 azul (atlas original, círculo), P2 vermelho (matiz `0.0`, saturação `×1.18`, valor `×1.28`, triângulo), P3 amarelo (matiz `0.105`, `×1.18`, `×1.88`, losango), P4 verde (matiz `0.34`, `×1.12`, `×1.48`, quadrado) — escada de luminância P1<P2<P4<P3 e emblema de costas `BackEmblem` com forma própria por jogador (`Emblem0..3`, só a ativa visível; `WizardPalette.build_back_emblem()`/`set_emblem_variant()`), para leitura de costas/longe/daltonismo: cor nunca é o único canal. `variant_name()`/`variant_color()` expõem nome/cor viva p/ greybox e HUD.
- **Proveniência (política de arte por IA, GDD §0.2 item 9):** arte final é gerada por IA ou derivada de modelo gratuito modificado por IA. Asset de terceiros só entra com licença comercial compatível (CC0/CC-BY ou equivalente; proibido NC/ND e "free for personal use") e linha em `docs/DEPENDENCIES.md` (URL, licença, data) no mesmo PR; nenhum asset pode imitar IP de terceiros (checagem visual no PR). Conteúdo gerado por IA é divulgado no formulário/página do Steam.

## 11. Export e Build

- Alvos do MVP: **Windows (D3D12) e Linux (Vulkan, x86_64) via Steam**, renderer Forward+, 60 fps (`≤16,6 ms`) 1080p em GTX 1060 (preset médio).
- **Shader Baker obrigatório (Godot 4.7.2-stable):** configurar no `M4.8`/`M4.9` para eliminar *shader stutter* na primeira partida em Windows e Linux.
- **Build para amigos (M1.8):** `tools/build/build.sh`, num clone limpo com `git lfs pull` feito, baixa o Godot e os templates da versão pinada, exporta os dois presets do `export_presets.cfg` (PCK fora do executável, sem `tests/` nem `tools/`), abre a cópia exportada para Linux e deixa em `builds/` um zip para cada sistema. É o mesmo comando no CI, em todo PR.
  - O script para se há mudança sem commit, se um export escreve `ERROR:`, se a cópia aberta escreve `ERROR:` ou `FALHA DE ASSET`, ou se ela não carrega o modelo do mago. Nenhuma suíte vê modelo que falta só no jogo exportado (`push_error` de `WizardVisual`).
  - A cópia para Windows não é aberta pelo script nem pelo CI, só à mão, antes de cada envio (passos abaixo).
  - Cada zip traz `LEIA-ME.txt` para quem recebe e a pasta `licencas/`, exigida pelas licenças do Godot e dos addons (`docs/DEPENDENCIES.md`).
- **Direct3D 12 no Windows (M1.8):** `rendering/rendering_device/driver.windows="d3d12"` no `project.godot`. Sem essa linha o jogo exportado abre em Vulkan, o padrão do motor nessa chave.
- **Número de versão (M1.8):** vem só de `application/config/version`, aparece no canto do menu e do lobby (`VersionLabel`) e é o que a porta da sala compara (§7). Toda build que vai para alguém tem número próprio: o script recusa um número cuja tag `v<versão>` esteja em outro commit.
- **Canal de distribuição (M1.8):** zip versionado, enquanto não houver app id próprio. Para mandar uma build:
  1. Subir `config/version` num PR, se o número atual já saiu.
  2. Rodar o script na `main` limpa.
  3. Abrir a cópia para Windows num PC com Windows e ver o menu com os magos.
  4. Ter a aprovação do Matheus para aquele envio.
  5. Criar o release com os dois zips, no commit que o script mostra no fim: `gh release create v<versão> builds/BROOMMATES-<versão>-*.zip --target <commit> --prerelease`. Ele guarda a cópia exata e cria a tag.
  6. Mandar a cada amigo o zip do sistema dele, direto, porque o repositório é privado.
- **App id Steam depois do teste com amigos (decisão de 24/12/2026):** até lá o desenvolvimento usa o app de testes da Valve (480), e a build do M1.8 vai para os amigos em zip versionado, não pela Steam. Criar o app, taxa, nome provisório e busca de marca USPTO/INPI continuam decisão humana (Matheus). O que o 480 não prova está na §7.1. A **página pública** continua decisão do `M4.10`, pós-gate de diversão; demo e Early Access usam o mesmo app id. Dono do build/distribuição em cada marco: item M1.8 no `docs/PROGRESS.md` (agente executa, Matheus aprova app id/marca e cada distribuição externa).
- Build precisa ser reproduzível de clone limpo: nenhum passo manual fora do script de build do `M1.8` (revisado no `M4.9`, que acrescenta QA pré-demo e Shader Baker). Incompatibilidade de versão entre builds é detectada na conexão com mensagem clara (M1.7, §7), nunca como dessincronia silenciosa: por isso toda build distribuída precisa de um número novo.

---

## 12. Arena Greybox M0 (`GreyboxArena`, M0.4)

Cena: `scenes/main/arena_base.tscn` (o cenário) · script: `scenes/main/greybox_arena.gd` (`class_name GreyboxArena`).
Duas cenas herdam dela: `scenes/main/game_world.tscn`, o treino de dois jogadores no mesmo PC com vassoura, caixas e objetivo, e `scenes/main/online_world.tscn`, a partida em rede com os magos (§7.2), a vassoura (§7.3), as caixas (§7.5), o Mercadinho de teto rasgado (`skylight_shop.tscn`, para o Modo Guindaste) e o poste de amarração (`mooring_post.tscn`), dentro da Ilha-Base e com a travessia e a ilha da noite (§12.1).
A arena é o espaço de teste do loop do M0; a vassoura (M0.3) integra nos pontos abaixo sem renomear nós.

| Nó | Tipo | Contrato |
| :--- | :--- | :--- |
| `GreyboxArena/SpawnPoints/SpawnPointP1` / `SpawnPointP2` | `Marker3D` | Spawns dos 2 jogadores locais; no treino, retorno do abismo usa o spawn mais próximo. `SpawnPointP3` e `SpawnPointP4` só existem em `online_world.tscn` |
| `GreyboxArena/SpawnPoints/BroomSpawnPoint` | `Marker3D` | Centro do `LandingPad` (`scenes/world/landing_pad.tscn`, o mesmo da ilha); a vassoura do M0.3 nasce/pousa aqui |
| `GreyboxArena/SpawnPoints/PropReturnPoint` | `Marker3D` | Props/`RigidBody3D` que caem no abismo retornam aqui (borda do poço) |
| `GreyboxArena/PerimeterWalls/*` | `StaticBody3D` | Layer `1` (`world_static`), muro de 1,6 m nos 4 lados do piso 40×40. Em `online_world.tscn` o do sul tem o portão da vila |
| `GreyboxArena/Obstacles/*` | `StaticBody3D` | Layer `1`; shapes fiéis ao mesh (caixa=`BoxShape3D`, barril/pilar=`CylinderShape3D`, bola=`SphereShape3D`) |
| `GreyboxArena/TestRings/TestRing1..3` | `Area3D` | Layer `7` (`trap_hazard`), mask `6` (detecta `player`+`broom`); sem colisão sólida |
| `GreyboxArena/Abyss/AbyssReturnZone` | `Area3D` | Layer `7`, mask `30` (detecta `player`+`broom`+`grabbable_loot`+`detached_props`) sob o poço `x[11,19] z[10,18]`. As quatro paredes do poço (`AbyssWall*/Body`) são sólidas, layer `1` |

Sinais (locais da cena, não autoload): `ring_passed(ring_index: int, body: Node3D)` e `body_returned(body: Node3D, return_point: Vector3)`. API: `get_spawn_point(player_index)`, `get_broom_spawn_point()`, `get_prop_return_point()`, `get_ring_count()`, `get_passed_ring_count()`, `is_in_abyss(position)`, `is_position_inside_bounds(position)`, `queue_return(body)`, `return_wizard(wizard)`, `place_wizard(wizard, target)`, `return_to(points: Node3D)` (de agora em diante, tudo volta a estes pontos), `reach: AABB` (o que está fora volta), `place_body(rigid, target)` (parado, naquele ponto). `grimoire_fell` sai no lugar da volta quando quem caiu é o Grimório (§7.7). Rede de segurança: corpo do grupo `players` fora de `reach` retorna ao spawn (no treino, abaixo de `y=-10` ou a mais de 28 m do centro) — ninguém cai no vazio sem recuperação. Em rede, `rescues_wizards` passa os magos para o `RescueSync` (§7.6). `WizardPlayerP2` é a 2ª instância do mesmo mago no `SpawnPointP2` com `local_player_index=1`, `owns_presentation=false` (sem câmera `current`, HUD oculta), `movement_reference_path=../WizardPlayer`, cápsula duplicada por instância e `color_variant=1`; prompts do P2 vão na linha secundária do HUD do P1 (`ArenaPrompts`); em rede, o `BroomSync` põe na arena os `CrewPrompts`, que dizem o que o assento do jogador faz e quem quer trocar com ele. Retorno do abismo/fora dos limites: mago sentado não é teleportado sozinho — quem retorna é a vassoura, ao `BroomSpawnPoint`, com a tripulação travada nos assentos; props soltos retornam ao `PropReturnPoint`. A rede também cobre a própria vassoura e tudo que estiver solto (`grabbable`, `detached_cosmetic`) fora dos limites. Placas `GreyboxArena/Sign*` (`StaticBody3D` layer `1` + `Label3D`) são a instrução diegética do gate. **Objetivo/falha cômica (Onda 3):** `GreyboxArena/ObjectiveDirector` (`scenes/main/objective_director.gd`, tuning `data/objective/guild_trial.tres`/`GuildTrialData`) — decolar com tripulação larga o relógio (40 s), anel na ordem +100/+3 s, fora de ordem +40, carga no cesto (`BroomCargo.get_score()`, pesada 150/leve 50 ou meta `score_value`) pontua enquanto estiver no cesto, pouso duro −50 e derrama a carga, fechar = ancorar com os 3 anéis (tempo restante ×2 de bônus; sem tempo fecha sem bônus); contador final no `RingCounter` + HUD do P1 (`set_objective`), sinais `objective_started/finished(final_score)/time_up/score_changed`. `Broom` emite `hard_landing(descent_speed)` (antes de `anchor_engaged`) e `crew_cosmetic_detached(slot)`; limiares no `BroomData` (colisão sentado ≥5,5 m/s solta chapéu, ≥7,0 barba; turbo+guinada cheia ≥7,5 m/s por 0,55 s arranca o chapéu; descida ≥2,5 m/s ao tocar = tombo coletivo via `SeatController.force_eject_tumble` + `BroomCargo.spill_all`). `GreyboxArena/TumblePad` (`scenes/traps/tumble_pad.gd`, layer 7/mask player) é o pad verdadeiro da placa TOMBO: pisar a pé tomba com chapéu/barba garantidos. Yaw do aprendiz 78°/s e `turbo_yaw_factor` 0,8 (raio de curva no turbo ≈9 m, cabe na arena de 40 m).

**Só em `online_world.tscn` (M2.0a):** os três `TestRing` ficam em diagonal (esquerda e alto, direita e baixo, esquerda e mais alto), com o segundo embaixo do `LowCeiling` (`scenes/main/low_ceiling.tscn`, layer `1`), um teto baixo com 4,3 m livres sobre os pilares do slalom. Ao lado da pista, a placa `FlightSign` (`scenes/main/flight_sign.tscn`, layer `1`) mostra o voo atual da dupla (§4.4), uma frase para cada assento na cor das setas dele e a tecla que troca. Trocar o voo apaga os anéis passados. Essa arena não tem o `ObjectiveDirector`: anel aqui não dá ponto nem conta tempo.

### 12.1 Ilha-Base, travessia e primeira ilha (M2.3)

Em `online_world.tscn` a arena é o pátio de treino da Ilha-Base, e a noite vai dali até a ilha.

| Nó | Tipo | Contrato |
| :--- | :--- | :--- |
| `HubIsland` | `Haven` (`scenes/world/hub_island.tscn`) | O gramado em volta do pátio e a vila: a repartição da Guilda, com o balcão da venda (§7.10) e o Mapa Estelar, o canto do espelho com os chapéus e barbas (§7.11), o orelhão e a oficina, com as três vassouras à venda. A bancada de conserto (M2.15) entra ao lado delas, se o M2.0f a aprovar |
| `Route` | `Route` (`scenes/world/route.gd`), no pouso da base | Põe a ilha onde o `RouteData` diz (§4.5), cria os anéis e espalha pedras e nuvens onde a vassoura não chega. `light_rings(homeward)` recomeça os anéis pelo lado de onde se parte |
| `Crossing` | `Crossing` (`scenes/world/crossing.gd`), depois da rota e do `TrapSync` | O que acontece no caminho: o empurrão dos anéis, as rajadas, os destroços (`DebrisField`) e os baús de balão (`SkyChests`) (§4.5). Na Ventania, também as nuvens das bordas da ilha (`EdgeGusts`, §7.11) |
| `Route/Island` | `Haven` | A ilha da noite, a partir do módulo 1: o estacionamento, com o pouso, dez `loot_spots`, dois altares, quatro `cart_spots` e uma loja fechada, a `PowerDoor` |
| `Route/GeneratedModules` | `IslandBuilder` | A passarela e os outros nove módulos, montados atrás do estacionamento pela seed da noite (§7.12) |
| `PowerDoor` | `scenes/world/power_door.tscn`, dentro do módulo | Uma porta de enrolar sem energia, com um `locked_spots` atrás dela. Sobe com um gerador ligado a até 8 m e desce quando ele para, mas nunca com um mago dentro. Cada computador decide sozinho pelo que já vê, e nada dela trafega |
| `BookStand` | `scenes/objects/book_stand.tscn`, ao lado do pouso | Onde o Grimório começa cada noite (§7.7) |
| `MarketLight` | `MarketLight` (`scenes/world/market_light.gd`), depois da rota | Leva a luz da base à do Mercadinho entre 170 e 40 m da ilha, pela câmera de cada tela (§10). Atrás do pouso ela fica inteira |
| `HubIsland/Dock` e `VillageGreen` | `dock.tscn` e `village_green.tscn` | Só enfeite, sem colisor: deque, postes, cordas e luzes; grama, flores, telhas e hera |
| `Route/Island/Dressing` | `market_dressing.tscn` | Só enfeite do estacionamento, sem colisor: neons, vitrines, hera, rachaduras, poças e destroços |
| `Expedition` | `Expedition` (`scenes/world/expedition.gd`), depois da rota | A viagem: chama o `GameManager` (§5.3), traz quem ficou para trás e mostra o relógio e o que falta fazer em casa |

- **`Haven`:** um lugar onde a vassoura atraca. `reach` é tudo o que fica entre as bordas dele e o ar em volta; `points` tem `SpawnPointP1` a `P4`, `BroomSpawnPoint` e `PropReturnPoint`.
- **Módulo de ilha:** a origem é o centro do pouso no estacionamento e o centro da célula nos outros (§7.12), no chão. Sólido opaco fica nas layers 1 e 10, e pelo menos um `Marker3D` está em `module_connectors`. `tests/island_module_tests.gd` confere isso, o caminho a pé e o orçamento da §10 em todo `scenes/world/modules/*.tscn`. Os altares são filhos do módulo, cada um com a sua `spell` (§7.12).
- **Onde a vassoura atracou por último é a casa de todos:** ao ancorar em outro `Haven`, o host leva para lá quem ficou para trás, e o que cair no caminho volta para lá. Um mago que cai volta para a vassoura, ou para lá se ela estiver cheia (§7.6). O grupo nunca se divide.
- **A noite começa** quando a vassoura sai do `reach` da base e acaba quando ela atraca na ilha e depois em casa. Dar meia-volta não gasta a noite.
- **Sozinho não há expedição:** a vassoura volta ao pouso da base e o HUD diz por quê (`expedition_needs_crew`). Quem ficou sozinho no meio da noite pode continuar.
- **Treino Livre:** o host sozinho na sala aperta "Treino livre" e joga na mesma cena, com o assento único da §4.1. As caixas e o poste do pátio são os alvos do guincho, e cair não custa nada (§7.6).
- **Treino no mesmo PC (`local_training`, M2 E2E):** clicar em "Treino no mesmo PC" no menu chama `NetworkManager.start_local_training()` (host offline funcional para RPCs `call_local`, sem anunciar sala na Steam/LAN) e abre `online_world.tscn` direto. Nesse modo, `Expedition.is_free_training()` é `false` (o ciclo completo — decolagem, tempestade, altares, magias, loot, venda e upgrades — funciona solo ou em dupla), `Broom.allow_solo_flights` libera `VOO 1/2/3` (`K`/Back) mesmo com 1 jogador, `LocalTraining` (`scenes/main/local_training.tscn`, `[E]`/`X`) alterna 1P solo ↔ 2P local no mesmo PC (`WizardPlayerP2`, `p2_*`, troca direta de assento), o P2 não tem peer e `WizardCrew.PARTNER_ID` (-1) é o que `SharedCrate.holder` guarda do que está nas mãos dele, e `Route` instancia `GalleryPortal` (`scenes/world/gallery_portal.tscn`) no cais para visitar `scenes/world/asset_gallery.tscn` (câmera livre WASD/mouse/gamepad com `Shift`/`RT` rápido, foco nos 10 `.glb` do M3 e retorno em `Esc`/`B`). `game_world.tscn` continua preservada para as 11 suítes M0/perf.
- **`Interactable`** (`scenes/world/interactable.gd`): `Area3D` que diz para que serve (`words`, com a tecla) e emite `used(wizard)` só na tela de quem usou, a até 2,4 m. No E, vem depois do item e antes da vassoura, menos com `comes_first`: aí vem antes de tudo, com as mãos cheias também, como o balcão durante a venda.
- **Orelhão (`phone.tscn`):** convida amigos da Steam ou mostra o endereço da sala. Quem entra por ele cai na partida em andamento.

---

## 13. Merge, Git LFS e Verdade do `PROGRESS.md`

Receita normativa (resumo no `README.md`). Contexto que a motivou: em 23/12/2026 os PRs do M0.3/M0.4/M0.5 estavam abertos e uma cópia local integrada marcava os itens `[x]` à frente da main, com o GLB do mago pendente de LFS no remoto — "concluído" e "main" divergindo é dívida bloqueante, não detalhe.

1. **1 módulo = 1 branch = 1 PR.** Integração local de vários PRs para testar é permitida; ela não conclui item nenhum. `[x]` em `docs/PROGRESS.md` significa **mergeado na main com CI verde no remoto**; trabalho só local/integrado é anotado como "(local, PR #N aberto)" no próprio item.
2. **Ordem de merge quando há PRs empilhados:** mergear na ordem de dependência declarada nos PRs (ex.: base → cena que a usa), rebase/atualização da branch seguinte contra a main nova e CI verde de novo antes de cada merge. Conflito em `.tscn`/`project.godot` resolve-se reabrindo a cena no Godot 4.7.2-stable e revalidando import + testes — nunca escolhendo um lado no escuro.
3. **LFS antes do merge de asset:** binários `png/glb/gltf/wav/ogg` entram só via Git LFS (`.gitattributes`; única exceção: os três arquivos da §10). Antes de pedir merge: `git lfs ls-files` lista o asset na branch; o arquivo commitado é ponteiro LFS válido e o objeto existe no remoto (clone limpo + `git lfs pull` baixa o binário real, tamanho confere); `*.import` e `*.uid` acompanham no mesmo PR. **Não mergear PR de modelo/arte antes de o binário estar na branch via LFS** — fallback greybox em código é transição, não substituto do asset no merge.
4. **Clone limpo importa:** quem mergeia (ou o CI, que baixa do LFS tudo o que o jogo usa, menos as imagens de `docs/`) prova que um clone novo importa headless sem `ERROR:`/`SCRIPT ERROR:` e a suíte `tests/run_tests.gd` passa. Asset que só existe na máquina de quem gerou não está entregue.
5. **Proveniência no mesmo PR:** asset gerado por IA ou de terceiros só mergeia com linha em `docs/DEPENDENCIES.md` (origem, licença comercial CC0/CC-BY ou próprio, data, modificação por IA) e checagem visual anti-IP registrada (§10).
6. **Pós-merge:** atualizar `docs/PROGRESS.md` na main (item `[x]` + PR) se o PR não o fez, apagar branch mergeada e registrar qualquer pendência que sobrou como item novo — pendência conhecida sem item é como a dívida volta.
