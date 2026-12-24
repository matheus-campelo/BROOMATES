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
| 4 | `grabbable_loot` | Itens físicos coletáveis, Grimório, Contrato (`RigidBody3D`) |
| 5 | `detached_props` | Chapéu e barba soltos no tombo (`RigidBody3D`, `detached_prop.tscn`) |
| 6 | `enemy` | Pombo Mutante, Fiscal da Guilda, Manequim, Sombra de Fenda |
| 7 | `trap_hazard` | Áreas/corpos de armadilhas (Ventilador, Mina de Mola, Esteira) |
| 8 | `interactable` | Altares de transcrição, terminais diegéticos, portas, placas de peso |
| 9 | `winch_target` | Alvos válidos de engate do guincho (baús de balão, âncoras, loot pesado) |
| 10 | `vision_occluder` | Geometria opaca usada no raycast de LOS da cabeça do mago (Manequim) |
| 11 | `metal_magnetic` | Objetos metálicos afetados pelo **Ímã Caótico** (carrinhos, minas, latas) |
| 12–16 | *(reservado)* | Não utilizar sem atualizar este documento |

### Matriz de Colisão Recomendada (Collision Mask)

| Entidade | Layer(s) | Mask (colide/detecta) | Observações |
| --- | --- | --- | --- |
| Mundo estático | `1` *(+ `10` se opaco)* | — | Paredes e prateleiras bloqueiam LOS do Manequim |
| Mago (`wizard_player`) | `2` | `1, 2, 3, 4, 6, 7, 8` | Empurra/sofre impacto de outros magos e inimigos |
| Vassoura (`broom`) | `3` | `1, 2, 3, 4, 6, 7` | Passageiros travados no assento ignoram colisão com o próprio casco |
| Loot físico (`loot_item`) | `4` *(+ `11` se metálico, `9` se rebocável)* | `1, 2, 3, 4, 6, 7` | Dano por impacto acima de 4 m/s |
| Chapéu/Barba soltos | `5` | `1` | Quicam apenas no cenário (evita travar mago/vassoura); Pombo detecta via `Area3D` |
| Inimigos (`BaseEnemy`) | `6` | `1, 2, 3, 4, 6, 7` | Pombo também consulta grupo `detached_cosmetic` |
| Armadilhas | `7` | `2, 3, 4, 5, 6` | Ventilador afeta magos, chapéus e loot |
| Raycast LOS Manequim | *(consulta)* | `1, 6, 10` | Origem na **cabeça do mago** — nunca no frustum da câmera |
| Raio do Ímã Caótico | *(consulta)* | `11` | Raio de 10m; puxa também minas/carrinhos |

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
| `throw_use` | Carregar arremesso ou usar item ativo (segurar para força) |
| `inspect_grimoire` | Erguer Grimório e aproximar câmera sobre o ombro |
| `inspect_contract` | Erguer Contrato da Guilda (cota/noite) sem pausar |
| `cast_spell` | Disparar magia selecionada do Grimório |
| `spell_cycle_next`, `spell_cycle_prev` | Alternar magia equipada no Grimório |
| `broom_yaw_left`, `broom_yaw_right` | Direção lateral da vassoura (Assento 1) |
| `broom_pitch_up`, `broom_pitch_down` | Altitude da vassoura (conforme tabela de assentos) |
| `broom_thrust`, `broom_brake` | Propulsão/turbo ou freio (conforme tabela de assentos) |
| `broom_action_primary` | Verbo ativo do assento (Turbo, Guincho, Escudo ou Isca) |
| `broom_horn` | Buzina Arcana (Assento 1 em grupo de 4; espanta pombos, atrai Fiscal 25m) |
| `broom_seat_swap` | Trocar de assento na vassoura em voo |
| `voice_ptt` | Push-to-talk do VoIP por proximidade (M1) |
| `voice_mute_toggle` | Mutar/desmutar microfone local (M1) |
| `ping_wheel` | Roda de pings/emotes (acessibilidade sem microfone) |
| `pause_menu` | Pausa/configurações (Esc / Start) — único menu em tela cheia permitido, fora da ação |
| `camera_left`, `camera_right`, `camera_up`, `camera_down` | Rotação da câmera no stick direito (gamepad); no mouse, o movimento do mouse gira a câmera direto, sem ação |

### 2.2 Split local exclusivo do M0 (2 jogadores no mesmo PC)

Prefixar ações locais do greybox M0 com `p1_` e `p2_` (ex.: `p1_yaw_left`, `p1_yaw_right`, `p1_turbo`, `p2_alt_up`, `p2_alt_down`, `p2_winch`), mantendo as ações canônicas prontas para o `PlayerInput` em rede no M1. Codificado no `project.godot`: p1 = A/D + Shift ou gamepad 0 (stick esquerdo + RT); p2 = setas ↑/↓ + Enter ou gamepad 1 (stick esquerdo + X). No M0, o código lê **só** `p1_*`/`p2_*` para a vassoura. Divisão implementada no M0.3 (tabela de grupo de 2 do GDD §3.2): **Assento 1 (p1)** = direção yaw/roll (`p1_yaw_left/right`) + Turbo (`p1_turbo`); **Assento 2 (p2)** = altitude (`p2_alt_up/down`), com hover ao soltar. O verbo do Assento 2 no GDD é o guincho (`p2_winch`), que só entra no M1.4 (Modo Guindaste proibido no M0) — **decisão M0.3:** no M0 `p2_winch` é **freio/âncora manual** do P2 (segurar zera a velocidade alvo; perto do chão e devagar, ancora na hora), para o P2 não ficar morto no gate; no M1.4 a ação volta a ser guincho. **Propulsão (decisão M0.3):** não há eixo de thrust no split, então a vassoura deriva para frente em cruzeiro lento constante (`cruise_speed`) e o turbo acelera até `max_speed`. **Âncora automática:** chão a ≤0,75 m da origem, velocidade <1,6 m/s e sem input de subida por 0,25 s; solta segurando `p2_alt_up` (>0,3) ou via `break_anchor()` (eventos/inimigos). **Carga no M0:** massa via `set_cargo(kg, lateral_m)`; caixas físicas no cesto entram pela mesma API com o loot do M0.4/M2.6.

### 2.3 Gamepad (paridade obrigatória)

Toda ação canônica tem binding de gamepad no `project.godot` (layout Xbox como referência; Godot mapeia os demais): stick esquerdo move/pilota, stick direito gira a câmera (`camera_*`), A pula, B agacha, X agarra/verbo do assento, Y grimório, Back contrato, LB/RB alternam magia, LT arremessa/freia, RT conjura/turbo, D-pad ↑ buzina, → troca de assento, ↓ push-to-talk, ← mute, RS roda de pings, Start pausa. Funcionalidade nova sem binding de gamepad não está pronta. Remapeamento pelo jogador é pós-MVP (configurações em `user://settings.cfg`, §8).

---

## 3. Node Groups

| Grupo | Quem entra | Quem consulta |
| --- | --- | --- |
| `players` | `wizard_player.tscn` | Inimigos, armadilhas, câmara fria, âncora |
| `broom` | `broom.tscn` | Magos, guincho, extração, Sombra de Fenda |
| `grimoire` | `grimoire.tscn` | Fiscal da Guilda, altares, balança arcana |
| `grabbable` | `loot_item.tscn`, `grimoire.tscn`, `guild_contract.tscn` | Mãos físicas do mago |
| `metal` | Itens/props metálicos (carrinhos, minas, latas) | Ímã Caótico |
| `detached_cosmetic` | `detached_prop.tscn` (chapéu/barba soltos) | Pombo Mutante, recolha pelo mago |
| `enemies` | Cenas derivadas de `base_enemy.tscn` | Magias, itens atordoadores, Sombra de Fenda |
| `noise_listeners` | Fiscal da Guilda *(e futuros ouvintes)* | `NoiseSystem` |
| `spell_altars` | `spell_altar.tscn` | Gerador de ilha, Grimório |
| `module_connectors` | `Marker3D` de encaixe nos módulos de ilha | `island_generator.gd` (BFS e snap) |

---

## 4. Schemas de `Resource` (`data/`)

Todos os arquivos de configuração são scripts `class_name` que estendem `Resource`, salvos como `.tres` em `data/`.

| Classe | Pasta | Campos principais (tipagem estrita) |
| --- | --- | --- |
| `SpellData` | `data/spells/` | `id: StringName`, `display_name: String`, `theme: StringName` (`&"everyday"` \| `&"post_apoc"`), `base_value: int`, `cooldown: float`, `max_charges: int`, `noise_radius: float`, `scene_effect: PackedScene` |
| `ItemData` | `data/items/` | `id: StringName`, `display_name: String`, `base_value: int`, `weight_kg: float`, `requires_two_hands: bool`, `is_metal: bool`, `is_scrap: bool`, `impact_damage_speed: float`, `noise_on_carry: float`, `noise_on_break: float`, `mesh_scene: PackedScene` |
| `BroomData` | `data/brooms/` | `id: StringName`, `display_name: String`, `cost: int`, `cargo_slots: int`, `max_speed: float`, `stability: float`, `wind_resistance: float`, `winch_strength: float`, `cruise_speed: float`, `vertical_speed: float`, `yaw_rate_deg: float`, `base_mass_kg: float`, `crew_member_mass_kg: float`, `lift_accel: float`, `forward_accel: float` |
| `CosmeticData` | `data/cosmetics/` | `id: StringName`, `display_name: String`, `slot: StringName` (`&"hat"` \| `&"beard"`), `cost: int`, `unlock_hint: String`, `mesh_scene: PackedScene` |
| `RouteModifierData` | `data/modifiers/` | `id: StringName`, `display_name: String`, `description: String`, `tier_min: int`, `loot_value_mult: float`, `loot_integrity_mult: float`, `gust_strength_mult: float`, `blackout_enabled: bool`, `pigeon_flock_bonus: int`, `extra_inspectors: int` |

### 4.1 Vassoura (`broom.tscn`, M0.3) — sinais e API

`Broom` (`RigidBody3D`, grupo `broom`, layer 3, mask 1/2/3/4/6/7) com marcadores `Seat1`/`Seat2`/`CargoAnchor`. Sinais: `anchor_engaged()`, `anchor_released()`, `cargo_changed(total_cargo_kg: float)`. API: `is_anchored()`, `set_cargo(kg: float, lateral_m: float)` (peso lateral entorta para o lado pesado), `set_crew_count(count: int)` (cada mago soma `crew_member_mass_kg` à massa), `break_anchor()` (eventos/inimigos quebram a âncora; nunca há botão de âncora), `get_total_mass_kg()`, `set_input_override(yaw, turbo, alt, brake)`/`clear_input_override()` (testes automatizados), `claim_seat(occupant)`/`release_seat(occupant)`/`get_seat_marker(i)`/`get_crew_count()`/`is_braking()`. Embarque (`scenes/player/seat_controller.gd`, emenda M0.3): `grab_interact` perto da vassoura ancorada ocupa o primeiro assento livre, trava na transformação do assento ignorando a layer do casco, desliga locomoção/mãos do mago (estado `SEATED`; A/D e Shift viram yaw/turbo) e a câmera, filha do mago, segue a vassoura; desembarque só com a vassoura ancorada. **Integração M0:** o avatar P2 (`accepts_local_input=false`, sem locomoção, M0.4) não lê `grab_interact`; embarca/desembarca junto com a tripulação quando o P1 embarca/desembarca, ocupando o assento livre seguinte — sem isso ele nunca alcança o pad. Na cena integrada a vassoura nasce instanciada no `BroomSpawnPoint` da arena e o `WizardPlayerP2` usa `color_variant=1` (M0.5). Sinais do `SeatController`: `boarded(seat_index: int)`, `disembarked()`. Massa total = casco + tripulação + carga; carga extra reduz subida, aceleração e guinada alcançáveis (efeito de peso, GDD §3.2).

---

## 5. Autoloads e Sinais Canônicos

> **Atenção:** Nenhum autoload deve ser registrado em `project.godot` (`[autoload]`) antes que o respectivo script exista e esteja validado no CI.

| Singleton | Caminho | Responsabilidade | Sinais canônicos previstos |
| --- | --- | --- | --- |
| `GameManager` | `res://autoload/game_manager.gd` | Estado da partida, ciclo de 3 noites, cota e timer da Tempestade Arcana | `phase_changed(new_phase: StringName)`, `night_started(cycle: int, night: int)`, `storm_timer_updated(seconds_left: float)`, `storm_expired()` |
| `NetworkManager` | `res://autoload/network_manager.gd` | ENet (LAN dev) / Steam P2P (externo), lobby host/join, RPCs e seed | `peer_connected_game(peer_id: int)`, `peer_disconnected_game(peer_id: int)`, `seed_synced(world_seed: int)`, `connection_state_changed(state: StringName)` |
| `EconomyManager` | `res://autoload/economy_manager.gd` | Sinergias do Grimório, página arrancada (teto 2 equipadas), saldo e upgrades | `balance_changed(new_balance: int)`, `quota_updated(paid: int, target: int)`, `torn_page_saved(spell_id: StringName)`, `cycle_quota_result(success: bool)` |
| `NoiseSystem` | `res://autoload/noise_system.gd` | Pulsos de ruído com raio por fonte (buzina 25m, quebra 15m, registradora 12m, torradeira/transcrição 10m, corrida 6m) | `noise_emitted(origin: Vector3, radius: float, source_tag: StringName)` |
| `AudioManager` | `res://autoload/audio_manager.gd` | Pool de SFX 3D espaciais e troca de ambiência por módulo | `ambience_changed(zone_id: StringName)` |
| `SaveManager` | `res://autoload/save_manager.gd` | Persistência local versionada (schema §8): progressão do grupo e configurações; só o host escreve economia | `save_loaded(version: int)`, `save_written()`, `save_recovered(from_backup: bool)` |

---

## 6. Protocolo de Testes Automatizados (CI)

Quando a primeira suíte de lógica pura for criada (ex.: BFS do gerador, economia/sinergia, ruído), adicione o runner em `res://tests/run_tests.gd` estendendo `SceneTree`. O workflow `.github/workflows/ci.yml` executará automaticamente:

```bash
godot --headless --path . --script res://tests/run_tests.gd
```

O script deve encerrar com `quit(0)` em sucesso ou `quit(1)` em qualquer falha de asserção.

---

## 7. Rede, Autoridade e RPCs

Modelo: **host-autoridade** (GDD §8), 2–4 jogadores, sem servidor dedicado, sem host migration no MVP.

| Entidade | Autoridade | Clientes |
| --- | --- | --- |
| Vassoura, guincho, Grimório, Contrato, loot, acessórios soltos | Host simula física | Interpolam transform; enviam só input/intenção |
| Mago do próprio jogador | Cliente prediz locomoção; host valida posição final | Interpolam os outros magos |
| Inimigos, armadilhas, Sombra de Fenda, timer da noite | Host | Interpolam / exibem |
| Economia, cota, apuração, upgrades | Host decide; resultado replicado | Exibem; nunca calculam saldo localmente |
| Seed da ilha, modificador de rota | Host sorteia e envia o inteiro | Geram localmente (determinístico, BFS) |

Regras de RPC:

- Cliente **nunca** chama RPC que altere estado do mundo diretamente: envia intenção (`request_*`, ex.: `request_grab(item_id)`, `request_transcribe(altar_id)`, `request_cast(spell_id, target)`) e o host valida distância, posse, cooldown e fase da noite antes de executar e replicar o resultado (`*_applied` / sincronização de propriedade).
- Todo RPC novo entra nesta seção no mesmo PR: nome, direção (cliente→host ou host→todos), parâmetros tipados e validação do host.
- Input de voo/assento trafega como estado contínuo amostrado (não como evento por tecla); verbos ativos (turbo, guincho, escudo, isca, buzina) trafegam como intenção discreta.
- Transporte atrás de interface única no `NetworkManager`: ENet (dev LAN) e Steam P2P/relay (externo, obrigatório antes de playtest externo). Código de gameplay nunca referencia o transporte diretamente.
- Desconexão de cliente: mago vira "ausente" no assento por até o fim da noite; rejoin com o mesmo peer/identidade retoma o assento. Desconexão do host encerra a sessão para todos com mensagem clara (sem migração no MVP).

## 8. Save e Persistência

- Um save local por instalação em `user://save.json`, escrito só pelo host/dono da progressão do grupo; clientes não escrevem economia.
- Schema mínimo versionado: `{ "version": 1, "balance": int, "cycle": int, "night": int, "quota_target": int, "torn_pages": { "<spell_id>": int }, "equipped_pages": [String], "broom_id": String, "cosmetics_unlocked": [String], "cosmetics_equipped": { "hat": String, "beard": String }, "settings": { } }`.
- Escrita atômica: gravar em `save.json.tmp`, validar JSON, renomear por cima; manter `save.json.bak` da versão anterior. Save corrompido/ilegível → carrega o backup; sem backup → começa novo sem travar o boot e registra o ocorrido no log.
- Mudança de schema incrementa `version` e traz migração testada em `tests/run_tests.gd` no mesmo PR.
- Game over do save (cota não paga, GDD §2.1): zera ciclo/saldo/upgrades conforme o GDD, **mantém** cosméticos desbloqueados.
- Configurações (volume, preset gráfico, sensibilidade, remapeamento) vivem em `user://settings.cfg`, separadas do save de progressão.

## 9. Addons e Dependências Externas

Política completa e registro vivo em [`docs/DEPENDENCIES.md`](DEPENDENCIES.md). Resumo obrigatório:

- **Nenhum addon entra sem registro** em `docs/DEPENDENCIES.md` no mesmo PR: nome, versão exata pinada, origem/URL, licença, motivo e plano de remoção.
- Addons são **vendorizados** em `addons/<nome>/` com a licença original preservada; proibido baixar dependência em tempo de build ou depender de AssetLib sem pin.
- Candidatos previstos (decisão nos spikes do M1, não antes): integração Steam (GodotSteam) para P2P/relay e solução de VoIP por proximidade. Se o spike de VoIP reprovar, corta-se a mecânica e assume-se Discord — não se empilha uma segunda lib de voz.
- CI não checa tipagem de código de terceiros em `addons/`, mas o import do projeto com o addon presente precisa passar headless.
- Assets de terceiros (modelos, áudio, fontes) seguem a mesma regra: origem e licença registradas; sem licença clara, não entra.

## 10. Pipeline de Assets

Guia visual e checklist completo Blender → `.glb` em [`docs/ART_DIRECTION.md`](ART_DIRECTION.md) (*Stylized Toy PBR* inspirado em *RV There Yet? × YAPYAP*, sem *toon outline* preto global).

- **Unidades/escala:** 1 unidade = 1 metro; mago com ~1,6 m de altura (toy, cabeça grande); pivô na base do objeto (chão), frente em `-Z`.
- **Modelos:** GLB em `assets/models/`, nome `snake_case` por categoria (`prop_crate.glb`, `module_shelf_a.glb`); silhuetas gordinhas, bordas chanfradas, smooth shading; sem texturas fotográficas nem UV complexo (palette atlas / triplanar, GDD §7).
- **Esqueleto unificado dos magos (15–18 ossos, `BoneAttachment3D`):** sockets fixos `HatBone`, `BeardBone`, `HandR`, `HandL`, `HeadBone` (alinhado ao `HeadAnchor` de LOS do Manequim).
- **Orçamento:** props ≤5k triângulos, módulo de ilha ≤60k, personagem ≤20k; texturas ≤1024² (atlas), materiais foscos `roughness` 0.70–0.92, `metallic` ~0; **≤2 luzes dinâmicas com sombra por módulo**, **≤700 draw calls/vista**, **≤1,5 GB VRAM** (1080p Preset Médio).
- **Áudio:** OGG em `assets/audio/` (`sfx_*`, `amb_*`), normalizado a −16 LUFS integrado para SFX de gameplay; sons importantes têm legenda (acessibilidade, GDD §7).
- **Audio Bus Layout (`assets/audio/default_bus_layout.tres`, criado no `M2.8`):** `Master` ← `SFX`, `Ambience`, `Voice`, `UI`.
- **Import:** arquivos `*.import` e `*.uid` sempre versionados; binários (png/glb/gltf/wav/ogg) via Git LFS (`.gitattributes`).
- Greybox usa primitivas do Godot com o material base toy; arte final substitui mantendo colisão, layers e conectores idênticos.
- **Mago (M0.5, antecipação do M4.1a/b):** modelo em `assets/models/char_wizard.glb` (2,02 m com chapéu, pivô na base, frente `-Z`, cápsula de colisão r=0,35 h=1,6 mantida — chapéu fora da colisão). Animações são procedurais em código (`WizardAnimations`/`WizardAnimationsExtra` → `AnimationLibrary` no `AnimationPlayer` do `VisualRoot`, blends por transição): nomes travados `idle`, `walk`, `run`, `crouch_idle`, `crouch_walk`, `jump`, `fall`, `carry_light_idle`, `carry_light_walk`, `carry_heavy_idle`, `carry_heavy_walk`, `tumble`, `pickup`, `land`, `land_hard`, `sit_idle`, `RESET`. Sobre a pose base roda a **camada de vida** (passe de 23/12/2026): três `SkeletonModifier3D` aditivos filhos do `Skeleton3D` — `WizardBreathModifier` (respiração/sway/troca de peso/cabeça), `WizardSecondaryModifier` (springs subamortecidos de `HatBone`/`BeardBone` + lag do manto) e `WizardArmModifier` (cotovelo vivo, lag/follow-through, tremor no pesado) — criados/alimentados por `WizardLifeRig` com velocidade/yaw reais do corpo e tuning em `data/animation/wizard_life.tres` (`WizardLifeData`). Estado é escolhido por `WizardAnimator.update_locomotion(..., seated = false)` (tombo > recolher > sentado > pouso > ar > agachar > carregar > locomoção); variantes de cor P1–P4 via `WizardPlayer.set_color_variant(0..3)` (remapeamento de matiz do atlas em runtime). Sem o GLB na branch (upload LFS pendente), `WizardVisual` monta o greybox do M0.2 — comportamento de transição, não contrato permanente.
- **Proveniência (política de arte por IA, GDD §0.2 item 9):** arte final é gerada por IA ou derivada de modelo gratuito modificado por IA. Asset de terceiros só entra com licença comercial compatível (CC0/CC-BY ou equivalente; proibido NC/ND e "free for personal use") e linha em `docs/DEPENDENCIES.md` (URL, licença, data) no mesmo PR; nenhum asset pode imitar IP de terceiros (checagem visual no PR). Conteúdo gerado por IA é divulgado no formulário/página do Steam.

## 11. Export e Build

- Alvos do MVP: **Windows (D3D12) e Linux (Vulkan, x86_64) via Steam**, renderer Forward+, 60 fps (`≤16,6 ms`) 1080p em GTX 1060 (preset médio).
- **Shader Baker obrigatório (Godot 4.7.2-stable):** configurar no `M4.8`/`M4.9` para eliminar *shader stutter* na primeira partida em Windows e Linux.
- `export_presets.cfg` é criado no `M4.9` com presets `Windows Desktop` e `Linux/X11`, saída em `builds/` (ignorado pelo Git), PCK embutido desligado até a demo; templates de exportação da **mesma versão pinada (4.7.2-stable)**.
- Build precisa ser reproduzível de clone limpo: nenhum passo manual fora do script de build registrado no PR do `M4.9`.
- Versão do jogo em `application/config/version` no `project.godot`, incrementada a cada build distribuída; demo e Early Access usam o mesmo app id Steam (decisão humana no `M4.10`).

---

## 12. Arena Greybox M0 (`GreyboxArena`, M0.4)

Cena: `scenes/main/game_world.tscn` · script: `scenes/main/greybox_arena.gd` (`class_name GreyboxArena`). A arena é o espaço de teste do loop do M0; a vassoura (M0.3) integra nos pontos abaixo sem renomear nós.

| Nó | Tipo | Contrato |
| :--- | :--- | :--- |
| `GreyboxArena/SpawnPoints/SpawnPointP1` / `SpawnPointP2` | `Marker3D` | Spawns dos 2 jogadores locais; retorno do abismo usa o spawn mais próximo |
| `GreyboxArena/SpawnPoints/BroomSpawnPoint` | `Marker3D` | Centro do `LandingPad`; a vassoura do M0.3 nasce/pousa aqui |
| `GreyboxArena/SpawnPoints/PropReturnPoint` | `Marker3D` | Props/`RigidBody3D` que caem no abismo retornam aqui (borda do poço) |
| `GreyboxArena/PerimeterWalls/*` | `StaticBody3D` | Layer `1` (`world_static`), muro de 1,6 m nos 4 lados do piso 40×40 |
| `GreyboxArena/Obstacles/*` | `StaticBody3D` | Layer `1`; shapes fiéis ao mesh (caixa=`BoxShape3D`, barril/pilar=`CylinderShape3D`, bola=`SphereShape3D`) |
| `GreyboxArena/TestRings/TestRing1..3` | `Area3D` | Layer `7` (`trap_hazard`), mask `6` (detecta `player`+`broom`); sem colisão sólida |
| `GreyboxArena/Abyss/AbyssReturnZone` | `Area3D` | Layer `7`, mask `30` (detecta `player`+`broom`+`grabbable_loot`+`detached_props`) sob o poço `x[11,19] z[10,18]` |

Sinais (locais da cena, não autoload): `ring_passed(ring_index: int, body: Node3D)` e `body_returned(body: Node3D, return_point: Vector3)`. API: `get_spawn_point(player_index)`, `get_broom_spawn_point()`, `get_prop_return_point()`, `get_ring_count()`, `get_passed_ring_count()`, `is_position_inside_bounds(position)`, `queue_return(body)`. Rede de segurança: corpo do grupo `players` abaixo de `y=-10` ou além de 28 m do centro retorna ao spawn — ninguém cai no vazio sem recuperação. Mago sentado (M0.3) não é teleportado sozinho: quem retorna é a vassoura, ao `BroomSpawnPoint`, com a tripulação travada nos assentos. A rede também cobre a própria vassoura fora dos limites (escapar por cima do muro não cai para sempre com a tripulação). `WizardPlayerP2` é a 2ª instância do mago no `SpawnPointP2` com `accepts_local_input=false` (sem câmera `current`, HUD oculta, cápsula duplicada por instância no `_ready` do `wizard_player.gd`): presença física para embarque no M0.3, sem input a pé/câmera próprios no M0.4. Placas `GreyboxArena/Sign*` (`StaticBody3D` layer `1` + `Label3D`) são a instrução diegética do gate.
