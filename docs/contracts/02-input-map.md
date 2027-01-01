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
| `pause_menu` | Pausa e configurações (Esc / Start) em painel lateral, sem parar a partida |
| `camera_left`, `camera_right`, `camera_up`, `camera_down` | Rotação da câmera no stick direito (gamepad); no mouse, o movimento do mouse gira a câmera direto, sem ação |

### 2.2 Split local exclusivo do M0 (2 jogadores no mesmo PC)

Prefixar ações locais do greybox M0 com `p1_` e `p2_` (ex.: `p1_yaw_left`, `p1_yaw_right`, `p1_turbo`, `p2_alt_up`, `p2_alt_down`, `p2_winch`, `p2_interact`, `p2_bell`, `p2_grab`, `p2_crouch`, `p2_move_*`, `p2_jump`, `p2_sprint`, `p2_throw`, `p2_camera_*`), mantendo as ações canônicas prontas para o `PlayerInput` em rede no M1. Codificado no `project.godot`: p1 = A/D + W + Shift ou gamepad **0** (stick esquerdo + RT); p2 = setas ↑/↓ + Enter ou gamepad **1** (stick esquerdo + X). **Devices (Onda 3):** todo evento de gamepad das ações canônicas é `device=0` (jogador local 1) e o das ações `p2_*` é `device=1` — `device=-1` em gamepad quebra o split (os dois controles disparam a mesma ação: o E compartilhado embarcava os dois). Teclado/mouse mantêm `device=-1` (não se aplica). **Tecla própria por jogador:** embarque/desembarque é `grab_interact` (E) só do P1 e `p2_interact` (Enter contextual: embarca/desembarca perto/ancorado, ajuda parceiro tombado perto, freia sentado em voo via `p2_winch` na mesma tecla, pula longe) só do P2; **assento amarrado ao jogador** (`SeatController.preferred_seat_index` + `BroomCrew.claim(occupant, preferred)`): P1 só Seat1, P2 só Seat2, mesmo embarcando primeiro. Sentado, `p2_bell` ([,] / Y do gamepad 1) é a campainha cômica do Assento 2 (som/VFX, sem efeito no voo; a Buzina Arcana é da partida em rede, §7.3). A vassoura não lê `Input.*`: lê os campos `seat_*` do snapshot do ocupante (ver §2.2, snapshot completo). Divisão implementada no M0.3 (tabela de grupo de 2 do GDD §3.2): **Assento 1 (p1)** = direção yaw/roll (`p1_yaw_left/right`) + acelerador (`broom_pitch_up`; o P2, quando está nesse assento, usa `p2_alt_up`) + Turbo (`p1_turbo`); **Assento 2 (p2)** = altitude (`p2_alt_up/down`), com hover ao soltar. O verbo do Assento 2 no GDD é o guincho (`p2_winch`), que só entra no M1.4 (Modo Guindaste proibido no M0) — **decisão M0.3:** no M0 `p2_winch` é **freio/âncora manual** do P2 (segurar zera a velocidade alvo; perto do chão e devagar, ancora na hora), para o P2 não ficar morto no gate. O treino no mesmo PC continua assim: guincho, Modo Guindaste e Buzina Arcana são da partida em rede (M1.4, §7.3). **Propulsão (M2.22):** de mãos soltas a vassoura deriva para frente (`drift_speed`), o acelerador vai até `cruise_speed` sem gastar turbo e o turbo vai até `max_speed`. **Âncora automática:** chão a ≤0,75 m da origem, velocidade <1,6 m/s e sem input de subida por 0,25 s; solta segurando `p2_alt_up` (>0,3) ou via `break_anchor()` (eventos/inimigos). **Carga no M0 (ligada em jogo, Onda 3):** `BroomCargo` (filho da vassoura) guarda caixas depositadas pelo verbo de agarrar perto da vassoura ancorada (E do P1, [,] do P2), trava no `CargoAnchor`, publica `set_cargo(kg, lateral_m)` (kg = `mass × 5`, lateral pelo lado do depositante, slots = `cargo_slots`) e o tilt de carga entorta o roll; tirar é F do P1 / [,] do P2 de mãos livres perto do cesto. Loot do M2.6 entra pela mesma API.

**P2 a pé no split (Onda 3 arquitetura, sem driver):** P1 e P2 são o **mesmo** `WizardPlayer`; muda o perfil do `PlayerInput` (`local_player_index`: 0 = canônico/gamepad 0, 1 = `p2_*`/gamepad 1), quem é dono de câmera/HUD (`owns_presentation`, só P1 na tela compartilhada) e a base de movimento do P2 (`movement_reference_path` → câmera do P1). Física, estamina, agachar, mãos e tombo são os mesmos componentes nos dois. **Snapshot completo** (`InputSnapshot`/`PlayerInput.make_snapshot()`/`inject_snapshot_data()`, 31 campos serializáveis): movimento/olhar, sprint/agachar/pulo, interagir, agarrar, arremessar, campainha, eixos `seat_yaw`/`seat_alt`, `seat_turbo`/`seat_brake`, verbo/troca de assento, troca de voo e verbos de Grimório/voz/ping. Ele não viaja pela rede quando o mago está a pé: vai o lugar, nunca a tecla (§7.2). Sentado na vassoura da partida em rede, vão os eixos do assento e as intenções (§7.3). **Árbitro único** (`InteractionArbiter`, prioridade −5 após a amostragem do `PlayerInput` em −10): único nó que decide o verbo do toque; `PlayerHands`/`SeatController` são executores sem leitura de `Input` (sem `consume_interact`/carimbo). `InteractDecision.of(wizard, press)` (`scenes/player/interact_decision.gd`) is the one place that says what the interact key (E, Enter) and the hands key (F, `,`) do on foot: action, target and words. The arbiter runs it, and `ArenaPrompts`/`CrewPrompts` print it, so a new action or reach goes there and not in the prompt scripts. The broom (3.2 m) and help (2.4 m) reaches live in `scenes/player/reaches.gd`. P1: E unificado (segurando guarda/solta; livre, alvo mais perto vence; sentado desembarca/nega), F tira do cesto ou carrega arremesso. P2: `,`/`p2_grab` só mãos/cesto (sentado = campainha), Enter/`p2_interact` contextual (ajuda > embarque; longe é pulo, sentado em voo é freio), `.` agacha, `/` corre, `M` arremessa, setas andam na base da câmera do P1.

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

**Dicas (M4.6a):** `PlayerInput` informa o último dispositivo local a `InputGlyphs`.
O menu e a galeria fazem o mesmo quando não há mago.
Escreva `[{grab_interact}]` para mostrar a tecla ou o botão de interação do `InputMap` e `[{p2_interact}]` para a ação de P2.
As placas e o HUD trocam as dicas sem recarregar a cena, inclusive quando um aviso ainda está visível.
Movimento do analógico dentro da zona morta não muda a dica.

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
`pause_menu` (Esc, Start) abre o painel de pausa com voz, configurações, retorno à partida e saída da sala ou do treino.
A partida continua atrás dele.
Com o painel aberto, `ui_cancel` ou um clique fora dele também fecha, o mago não lê os controles e o D-pad só anda pelo painel.
O menu principal, a sala e a pausa abrem o mesmo painel de configurações (§8).
`ui_cancel` volta um nível por vez e devolve o foco ao botão que abriu o painel.
Remapear teclas continua fora do MVP.

**Voz na sala (M2.21):** T e D-pad ↓ também seguram para falar, e N desliga e liga o microfone.
O botão com o estado do microfone, ou Start, abre os mesmos ajustes, e Esc, B ou um clique fora os fecha.
Com eles fechados, Esc e B saem da sala.
No gamepad o mudo fica nos ajustes, porque o D-pad ← anda entre os botões.

---

