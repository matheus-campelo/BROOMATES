## 4. Schemas de `Resource` (`data/`)

Todos os arquivos de configuração são scripts `class_name` que estendem `Resource`, salvos como `.tres` em `data/`.

| Classe | Pasta | Campos principais (tipagem estrita) |
| --- | --- | --- |
| `VfxTuningData` | `data/vfx/vfx_tuning.tres` | `max_particles_per_effect: int`, `quality_scale: float`; magias: `push_color`, `lift_color`, `spell_color`, `spell_back_color`, `magnet_color`, `magnet_tip_color` (`Color`), `spell_energy`, `push_sec`, `swap_sec`, `magnet_sec` (`float`) |
| `SpellData` | `data/spells/` | `id: StringName`, `display_name: String`, `theme: StringName` (`&"everyday"` \| `&"post_apoc"`), `base_value: int`, `cooldown: float`, `max_charges: int`, `noise_radius: float`, `scene_effect: PackedScene` |
| `ItemData` | `data/items/` | `id: StringName`, `display_name: String`, `base_value: int`, `weight_kg: float`, `requires_two_hands: bool`, `is_metal: bool`, `is_scrap: bool`, `is_shiny: bool`, `impact_damage_speed: float`, `noise_on_carry: float`, `noise_on_break: float`, `noise_on_use: float`, `spawn_weight: float`, `mesh_scene: PackedScene` |
| `BroomData` | `data/brooms/` | `id: StringName`, `display_name: String`, `cost: int`, `cargo_slots: int`, `max_speed: float`, `stability: float`, `wind_resistance: float`, `winch_strength: float`, `drift_speed: float`, `cruise_speed: float`, `vertical_speed: float`, `yaw_rate_deg: float`, `base_mass_kg: float`, `crew_member_mass_kg: float`, `lift_accel: float`, `forward_accel: float`, `turbo_drain_per_s: float`, `turbo_regen_per_s: float`, `turbo_recover_charge: float`, `turbo_yaw_factor: float`, `impact_wobble_speed: float`, `hat_detach_impact_speed: float`, `beard_detach_impact_speed: float`, `hat_wind_speed: float`, `hat_wind_time_s: float`, `hard_landing_speed: float`, `hard_landing_tumble_s: float`, `shield_time_s: float`, `shield_cooldown_s: float`, `bait_throw_speed: float`, `bait_life_s: float`, `horn_cooldown_s: float`, `cargo_spill_speed: float`, `winch_aim_cos: float` (cosseno do ângulo da mira do guincho, §4.2), `kit: PackedScene` (o modelo desta vassoura, com o cesto e os encaixes, §4.2), `pitch: String` (o que a oficina escreve dela) |
| `CrewSeats` | `data/brooms/crew_seats.tres` | `solo: Array[BroomSeatData]` (Treino Livre, um assento só), `group_2`, `group_3`, `group_4`, `diagonal`/`split` (dupla nos outros dois voos, §4.4). Um arquivo só para todos os modelos, porque upgrade nunca muda quem pode jogar (GDD §3.2) |
| `CosmeticData` | `data/cosmetics/` | `id: StringName`, `display_name: String`, `slot: StringName` (`&"hat"` \| `&"beard"`), `cost: int`, `unlock_hint: String`, `mesh_scene: PackedScene` |
| `EconomyData` | `data/economy/` | `quota_2_players`, `quota_3_players`, `quota_4_players`, `inspection_fee`, `rescue_cost`, `copy_worth_percent` (todos `PackedInt32Array`), `pure_edition: float`, `anomalous_fusion: float`, `max_page_charges: int`, `max_equipped_pages: int`, `route_risk_pay: float`, `place_risk: Dictionary[StringName, int]` (§4.4) |
| `RouteData` | `data/routes/` | `distance_m: float`, `climb_m: float`, `ring_count: int`, `ring_margin_m: float`, `ring_swing_m: float`, `ring_lift_m: float`, `ring_align_deg: float`, `ring_push: float`, `ring_push_s: float`, `debris_per_leg: int`, `debris_near_m: float`, `debris_far_m: float`, `debris_smallest: float`, `debris_largest: float`, `debris_turn_deg_s: float`, `chest_count: int`, `chest_aside_m: float`, `gust_count: int`, `gust_aside_m: float`, `gust_reach_m: float`, `gust_width_m: float`, `gust_push: float`, `gust_rest_s: float`, `gust_warn_s: float`, `gust_blow_s: float`, `raid_s: float`, `storm_build_s: float`, `storm_darkness: float` (0 a 1) (§4.5) |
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

**O que muda de um modelo para o outro (M4.2b):** `Broom.wear(model)` troca os dados e o visual, e `BroomLook` (o nó `Visual`) põe o kit daquele modelo no lugar do anterior.

- **Kit** (`scenes/vehicles/kits/`): o nó `Model` é o `veh_broom_*.glb`. Ele traz quatro encaixes vazios, `WinchMount`, `HornMount`, `ShieldMount` e `AnchorMount`, e as ferramentas vão para o lugar deles.
- **Cesto:** o nó `Model/Basket` gira em torno da própria base, com a malha `BasketMesh` e o vazio `Rim` no canto de dentro da borda. Ele se inclina 2,5 vezes o que a vassoura inclina, até 0,3 rad, e balança antes de parar.
- **Carga:** o `CargoAnchor` acompanha o cesto. `CargoPile` põe cada peça do lado em que ela pesa, com apoio embaixo, e a pilha não passa de 1,45 m.
- **Âncora:** `AnchorMesh` desce até o chão conforme `get_anchor_progress()` e some quando recolhida.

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
- **Risco paga:** cada ponto de risco da rota acima do primeiro vale `route_risk_pay` a mais em cada peça. `place_risk` diz o risco de cada módulo da ilha, pelo nome do arquivo da cena, e vale 1 para o que não está nele (§7.10).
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
  Na metade dela (`half_raid_s()`) a Rádio Fenda avisa (§7.16).
- **`storm_build_s` e `storm_darkness`:** nos últimos `storm_build_s` segundos dela a tempestade se arma (§7.16), e `storm_level()` diz quanto, de 0 a 1.
  `storm_darkness` é quanto do caminho até a luz do Apagão a ilha anda até lá: 0,35 deixa ver o corredor sem lanterna, e 0,6 já o deixava quase preto.

O nó `Crossing` (`scenes/world/crossing.gd`), em `online_world.tscn`, põe o que há entre os anéis.
O `CrossingLayout` sorteia os lugares da seed da noite (§7.12), então todo computador mostra a mesma travessia sem RPC novo.
Um trecho é o caminho de um anel ao seguinte, e a linha reta entre os dois está sempre livre de destroços.
Distâncias, forças e tempos ficam todos no `RouteData`.

| O que há | Como se vê | O que faz |
| --- | --- | --- |
| Anel (`Route`, `ring_*`) | O próximo fica aceso, com o vento girando dentro dele (`Visual/Light`), e um vento vem atrás da vassoura quando ele empurra | Quem o cruza a até `ring_align_deg` da reta, na ida ou na volta, ganha `ring_push` m/s² por `ring_push_s`. Torto, só acende o próximo |
| Destroços (`DebrisField`, `debris_*`) | `debris_per_leg` por trecho, girando devagar | São sólidos: batida balança a vassoura e, mais rápida, custa chapéu e barba (`BroomImpact`, §4.1) |
| Rajada (`Gust`, `gust_*`) | Uma nuvem de cara emburrada ao lado do trecho. Por `gust_warn_s` ela incha e acende as bochechas (`Gust.glow()`), com a legenda "Rajada chegando", e os primeiros riscos mostram por onde o vento vai | Sopra atravessado por `gust_blow_s` e descansa `gust_rest_s`. A força é `gust_push × strength × (1 − wind_resistance)`, em m/s². `strength` é 1, menos na Ventania (§7.11) |
| Baú de balão (`SkyChests`, `chest_*`) | Um baú pendurado de um balão com a chama acesa | O guincho o solta, e o balão estoura. Daí em diante é loot como outro qualquer (§7.10). Se cair no caminho, volta a pender de um balão |

- **Controles nunca mudam:** só o host empurra, sempre por fora (`apply_central_force`), e nada vira a vassoura nem troca o que uma tecla faz. A força é por massa, então o empurrão é o mesmo com dois, três ou quatro a bordo. Ancorada, a vassoura não sente nada.
- **O mesmo relógio:** as rajadas e os destroços usam a hora do `TrapSync` (`beat_s`, §7.13).
- **Pelo menos um baú fica fora do vento**, para quem quiser pescar com calma.
- **`Gust` serve fora da travessia:** quem tem uma diz a hora (`run`) e pergunta o vento de um lugar (`wind_at`). É a mesma que a Ventania põe nas bordas da ilha (§7.11), e é dela que o M2.18 parte.
- **`Gust.strength`:** multiplica a força, e a nuvem cresce e os riscos correm junto, para quem olha saber antes que ela sopra mais.

`tests/crossing_check.gd` joga a travessia com dois jogos no mesmo PC e um terceiro que entra depois, `tests/crossing_layout_tests.gd` confere os sorteios de 300 noites, `tests/crossing_look_tests.gd` confere que as bochechas acendem um segundo antes do vento e que um anel já cruzado se distingue do próximo, e `tests/local_training_check.gd` pesca um baú no treino, com um e com dois jogadores.

---

