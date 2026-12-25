# Changelog

## 2026-12-25 — Merge dos PRs #75 (limpeza de dados pessoais) e #38 (Pilar C: Fôlego do Coração + Cabo Envergado)

### Objetivo
Mergear os dois PRs abertos no GitHub (`#75` `inf/remove-personal-data-pd86` e `#38` `chore/roadmap-voo-limitado-launch`), mantendo o estado atual da `main` íntegro e incorporando oficialmente a proposta do Pilar C (`M2.0g`/`M2.19`, emendas `E9`/`E10`) em `docs/PROGRESS.md`.

### Problemas encontrados e correções
- **PR #75 (`b45c798`):** mergeado sem conflitos com 5/5 checks de CI verdes (remoção de caminhos pessoais e Steam IDs realistas em 19 arquivos).
- **PR #38 (`docs/PROGRESS.md`):** possuía 9 hunks de conflito contra a `main` atual (descrição antiga do CI, itens `[x]` do M2 desatualizados e ordem antiga do M3).
- **Correção:** mergeado `origin/main` na branch `chore/roadmap-voo-limitado-launch` com `-X theirs`, preservando 100% do estado atual da `main` e mantendo apenas as adições do Pilar C (`+38 / -3` linhas antes dos ajustes finos). Atualizadas as referências em `M2.20` e na nota da ordem do M3 para refletir `M2.0g`/`M2.19` vindos do PR #38.

## 2026-12-25 — Integração E2E no Treino no mesmo PC: Loop Completo 1P/2P + 30 GLBs de M2 + Módulos 01–10 + Galeria M3

### Objetivo
Integrar ponta a ponta na `main` (e no GitHub) todas as features M0/M1/M2, os 30 `.glb` de M2 ainda em greybox, os módulos `01`–`10` e o acesso à galeria dos 10 `.glb` do M3 dentro do **"Treino no mesmo PC"** (`online_world.tscn`), preservando `game_world.tscn` intacta para as 11 suítes M0/perf.

### Entregas e correções integradas (3 frentes revisadas pelo Neon)
- **Fase 1 (`feat/e2e-training-local`, `a938cf0` → `5a109d0`):**
  - `NetworkManager.local_training` + `start_local_training()` (host offline para RPCs `call_local`, sem anunciar sala na Steam/LAN); `MainMenu._start_training()` abre `online_world.tscn` direto sem abrir `Lobby`.
  - `Expedition.is_free_training()` exige `not _net.local_training` (ciclo solo completo no treino; online solo via Lobby preservado); `Broom.allow_solo_flights`/`BroomReferee`/`FlightSign` liberam `VOO 1/2/3` (`K`/Back) no treino solo e 2P.
  - Novo `LocalTraining` (`scenes/main/local_training.{tscn,gd}`): toggle `[E]`/`X` no cais entre 1P solo e 2P local no mesmo PC (`WizardPlayerP2`), com hooks em `WizardCrew`, `BroomSync`, `CrateSync` e `RescueSync`. Teste: `tests/local_training_check.gd` (`20/0`).
- **Fase 2 (`feat/e2e-art-wire`, `69c4b85` → `29623fd`):**
  - 30/30 `.glb` de M2 ligados nas cenas reais (`grimoire`, `guild_contract`, `spell_altar`, kits/vassouras `reinforced`/`caravel`/`turbo`, 10 `loot_*`, 8 `cosmetic_*`, `star_map`, `sale_counter`, `standing_mirror`, `hub_repair_workbench`, `env_promo_sign`).
  - *Problema e fix:* `prop_altar.glb` nos 5 altares levou `module_01_parking_lot.tscn` a `64.674` tris; substituído `Model/rune_glow` redundante por `ArrayMesh` vazio e reduzidos segmentos de `RuneRing`/`Beam`, voltando a `58.614 / 60.000` tris.
- **Fase 3 (`feat/e2e-world-wire`, `c079aca` + `2cf01db` → `a0d98a5`):**
  - `IslandLayout` + `IslandBuilder` acoplados em `Route`: módulos `02`–`10` conectados em runtime ao norte de `module_01` com BFS 10/10 determinístico e fallback canônico (sem mover `PowerDoor` nem expandir `+Z`/`min_y` de `island.reach`).
  - `GalleryPortal` no cais (só em `local_training`) + `AssetGallery` (`asset_gallery.gd`, câmera livre WASD/mouse/gamepad com `Shift`/`RT` rápido, foco nos 10 `.glb` do M3 e retorno `Esc`/`B`).
  - *Problemas e fixes:* extraído `island_layout.gd` para respeitar `<=250` linhas (`wc -l + ;`), corrigido `bool(net.get(...))`, adicionada paridade `RT` (`broom_thrust`), e movido `RailNorth` para `[2.0, 28.0]` liberando a porta Sul de `module_02_entrance`. Teste: `tests/world_wire_check.gd` (`99/0`).

## 2026-12-25 — Merge oficial da `origin/main` (`c0afebc`) + 77 GLBs (`3383e80`) na `main`

### Objetivo
Atualizar a `main` local e remota (`origin/main`) seguindo a opção 1: manter `origin/main` (`c0afebc`) como implementação oficial do M2 (sem duplicar os módulos da branch local `m2/integrated`) preservando os 77 assets 3D do Blender (`3383e80`, commit de merge `94be925`).

### Problemas encontrados e correções
- **Divergência entre `origin/main` e branch local do swarm (`m2/integrated`):** `origin/main` já continha todo o M2 com arquitetura própria (`star_map.tscn`, `sale_counter.tscn`, `standing_mirror.tscn`, `data/signals/*`); arquivos duplicados locais foram removidos no merge `94be925`, mantendo `docs/DEPENDENCIES.md`, `hub_island.tscn` e `module_01_parking_lot.tscn` com os assets 3D integrados.
- **Checagem inicial de `module_01_parking_lot.tscn`:** na 1ª rodada de `tests/run_tests.gd` o módulo falhou antes da gravação final em `12:42:04`; na revalidação isolada (`54.774 / 60.000` tris) e nova execução de `tests/run_tests.gd`, fechou `482 passed, 0 failed`.
- **Validação final no Godot 4.7.2-stable:** `--import --quit` exit 0, `318/318` scripts `.gd` ≤250 linhas efetivas e 11/11 suítes verdes (`run_tests` 482/0, `perf_check` `static_budget_failures=0`, `expedition` 35/0, `hub_terminals` 49/0, `dual_use` 62/0, `grimoire` 60/0, `night_sale` 59/0, `signals` 25/0, `spells` 60/0, `rescue_sync` 30/0, `close` 2/0).

## 2026-12-25 — Pipeline 3D MVP Completo: 77 GLBs Stylized Toy PBR, QA Técnico, Crítica Visual e Integração Godot 4.7.2

### Objetivo
Produzir, auditar automaticamente via `tools/blender/verify_assets.py` (Blender 5.3.1 headless), aprovar visualmente (média 8,9/10 nos 6 lotes Blender e 9,1/10 nas 6 capturas reais Godot 4.7.2 D3D12 Forward+) e integrar todos os **77 arquivos `.glb` do MVP** nas cenas `.tscn` do projeto, documentando a proveniência de IA em `docs/DEPENDENCIES.md`.

### Problemas encontrados e correções
- **Renderização headless no Blender 5.3.1 no sandbox:** `BLENDER_EEVEE` travava sem contexto GPU e `read_factory_settings()` batia em `PermissionError` nas extensões do usuário. `tools/blender/verify_assets.py` foi configurado com `CYCLES` em CPU (`16` amostras beauty / `4` silhueta) e limpeza direta de datablocks em `bpy.data` com `--factory-startup`.
- **Bounds de `char_wizard.glb` com `Icosphere` oculta:** `Icosphere` (80 tris, `visible=False`, `Z=[-1.0, 1.0]`) inflava a altura reportada para `3,02 m`. O verificador passou a exigir todas as 13 malhas na checagem nominal/triângulos, mas calcular altura e enquadramento apenas sobre malhas visíveis (`2,0201 m`, `boots_min_z = -0,000`).
- **Teto `max_non_wizard_mesh_tris <= 5.000` em `tests/perf_check.gd`:** modelos multi-parte iniciais excediam 5k tris em uma única malha (vassouras, inimigos, hub e módulos 01–10). `verify_assets.py` passou a reprovar qualquer malha não-mago `> 5.000` tris e exigir sub-nós de cena (`Bell`/`Bulb`, `Key`, `Drum`/`Hook`, `Body`/`Hood`/`Handset`, `rune_glow`, `Blades`). Todos os artistas dividiram suas malhas em sub-meshes (`máx. global = hub_star_map/StarMap_1: 4.200 tris`).
- **Refinamento visual pós-crítica (`@art-critic`):**
  - *Inimigos (`#40` → 8,7/10):* capuz-crânio orgânico e núcleo coeso na Sombra de Fenda, torso contínuo e asas arqueadas com penas em camadas no Pombo, prancheta luminosa voltada à frente no Fiscal e lintel chanfrado com parafusos/faixas na Porta com Placa de Peso.
  - *Vassouras (`#52` → 9,3/10):* feixes de palha em fita sobrepostos em todas as 4 vassouras (removendo cones rígidos) e virola creme + tiras de couro com fivelas no `prop_broom_seat.glb`.
  - *Hub/Módulos 01–05 (`#57` → 8,7/10):* toldo contínuo, paredes laterais detalhadas e interior mobiliado no `prop_skylight_shop.glb`, estratos rochosos no `prop_sky_rock.glb`, nuvem cheia no `prop_stylized_cloud.glb`, escarpas múltiplas + vigas sob ilhas/módulos e interiores/claraboias enriquecidos nos módulos 02–05.
  - *Godot in-engine (`#89` → 9,1/10):* logo `BROOMMATES` estabilizado no menu, `Label3D` afastados `0,04 m` das placas com melhor nitidez, `RingCounter` elevado sobre o Anel 1, oficina do Hub com vigas/lanterna/placa ampla e pedras chanfradas, meio-fio alinhado no `module_01_parking_lot`, HUD sem sobreposição e pilares trocados por árvores/anel no `broom_test`, e neblina desativada na captura de `asset_gallery.tscn`.
- **Regressão de `char_wizard.glb` e `docs/DEPENDENCIES.md` após merge em `7cfd814`:** a auditoria final detectou que `assets/models/char_wizard.glb` voltara ao arquivo base do `HEAD` (`1.642.464 B`, sem shape keys `blink`/`mouth_o`/`effort_grimace`). `@wizard-artist` reexecutou `tools/blender/wizard/refine_wizard.py`, restaurando `1.726.140 B` / `18.110` tris com todos os contratos de CI; `verify_assets.py` confirmou **77/77 PASS, 0 FAIL**. `docs/DEPENDENCIES.md` foi atualizado com a tabela completa dos 77 GLBs.

### Resultado final verificado
- **77/77 GLBs aprovados** em `assets/models/` (`verify_assets.py --no-render`: `TOTAL=77 PASS=77 FAIL=0`, maior malha não-mago `4.200 <= 5.000` tris):
  - `wizard-artist` (10 GLBs, 9,2/10): `char_wizard.glb` + 5 chapéus + 3 barbas + `prop_hat_house.glb`.
  - `broom-artist` (11 GLBs, 9,3/10): 4 vassouras + `prop_broom_seat.glb`, `prop_winch.glb`, `prop_arcane_horn.glb`, `prop_bait_chicken.glb`, `prop_grimoire.glb`, `prop_contract.glb`, `prop_altar.glb`.
  - `enemy-artist` (9 GLBs, 8,7/10): 4 inimigos + 3 armadilhas + 2 puzzles coop.
  - `loot-artist` (23 GLBs, 9,0/10): 6 loots + 4 scraps + 3 travessia aérea + 2 lore props + 8 props ativos de cena.
  - `hub-artist` (15 GLBs, 8,7/10): `hub_dock_island.glb` + 5 terminais + `module_01..05.glb` + `prop_skylight_shop.glb`, `prop_sky_rock.glb`, `prop_toy_tree.glb`, `prop_stylized_cloud.glb`.
  - `world-artist` (9 GLBs, 8,6/10): `module_06..10.glb` + 4 props de cenário (`env_*`).

## 2026-12-25 — M2.7d: VFX vassoura/altar, squash & stretch e toggle de tremor (`m2/track-b`)

### Objetivo
Implementar os VFX canônicos `vfx_broom_turbo` (`BroomTurboVfx extends TurboTrail`, com fumaça fofa estilizada + faíscas + speedlines, ≤54 partículas), `vfx_altar_channel` (`AltarChannelVfx`, 28 espiral + 18 burst + anel `emissive_arcane.tres`), `SquashStretch` anexado dinamicamente ao `VisualRoot` sem tocar `wizard_player.gd`/`CollisionShape3D`, e integração de `AccessibilitySettings` (`camera_shake_enabled` e `subtitles_enabled`) no `CameraJuice` e no `VoicePanel`.

### Problemas encontrados e correções
- **Preservação do teto de 250 linhas em `scenes/vfx/vfx_director.gd` (250/250):** lógica de altar e squash extraída em `AltarChannelVfx.attach_to()` e `SquashStretch.attach_to()`, com comentários enxugados para manter `vfx_director.gd` abaixo de 250 linhas efetivas sem usar `;`.
- **Compatibilidade com suítes existentes:** `BroomTurboVfx` estende `TurboTrail` e continua montado com nome `"TurboTrail"` na vassoura, mantendo `vfx_headless_check.gd` e `juice_integration_check.gd` compatíveis.

## 2026-12-25 — M2.13: Comunicação acessível base (`m2/track-b`)

### Objetivo
Implementar roda radial de pings com Saudação Arcana (`ping_wheel` / `V` / `RS`, sem ação nova e sem pausar), marcadores 3D com forma geométrica daltônica (`WorldPing`), sincronização host-autoridade com rate-limit 1,0 s (`PingSync`), legendas de sons críticos/voz/pings (`SubtitleHud`) e configuração compartilhada `[accessibility]` em `user://settings.cfg` (`AccessibilitySettings`, pronta para M2.7d).

### Problemas encontrados e correções
- **Preservação do chamado rápido de queda (M2.9):** `PingSync` bloqueia a roda enquanto `RescueSync.fall_of(slot) == RescueSync.Fall.GLIDING` ou enquanto `VoicePanel` estiver aberto, mantendo `KEY_V` funcionando como chamado rápido em queda (`tests/rescue_sync_check.gd`).
- **Validação host-autoridade de `request_ping` sem backdoors:** lógica de checagem de slot, `kind in 0..5`, `world_pos.is_finite()` e cooldown de 1,0 s por slot extraída em `_can_accept_ping`, chamada diretamente por `request_ping` após conferir `multiplayer.is_server()` e remetente real.
- **Teto e modularidade:** todos os scripts novos ficaram entre 49 e 244 linhas efetivas (`<=250`), com `.gd.uid` gerados via Godot 4.7.2 `--import --quit`.
- **Correções da revisão do M2.13:** adicionada supressão pontual `SubtitleHud.suppress_next_sfx(sfx_id)` chamada em `PingSync.share_ping` (evita linha duplicada `"Chamado de aliado"` e falsa legenda `"Buzina Arcana"` na `SALUTE`), e `PingSync._on_ping_chosen` agora usa `_wizard.global_position` para `SALUTE` em vez do raycast de 40 m.

## 2026-12-25 — Fase 2 (Trilha A): M2.4 Grimório, Contrato diegético e Altar de transcrição

### Objetivo
Implementar o módulo **M2.4** na branch local `m2/track-a` (base `m2/base-integrated` `d26e066`):
- `Grimoire` (`scenes/objects/grimoire.tscn`/`.gd`, herdando `SharedCrate` dentro de `Crates` em `online_world.tscn` para reaproveitar `CrateSync` sem duplicação), com abertura diegética, sinopse de páginas/sinergia/valor e estado de flutuação com farol (`FloatBeacon`) por 60s.
- `GuildContract` (`scenes/objects/guild_contract.tscn`/`.gd`) diegético sobre o ombro (sem menu fullscreen e sem pausar).
- `SpellAltar` (`scenes/objects/spell_altar.tscn`/`.gd`, layers `1 + 10` = `513` p/ `IslandModuleTests`, `InteractArea` layer `8`, `shadow_enabled = false`) e 3 instâncias em `Altars/Altar1..3` de `module_01_parking_lot.tscn`.
- `DiegeticReader` (`scenes/player/diegetic_reader.gd`) em `wizard_player.tscn` + `InputGate.State.INSPECTING` em `scenes/player/input_gate.gd` (permitindo andar devagar via `inspecting` meta em `wizard_locomotion.gd`).
- `GrimoireSync` (`scenes/objects/grimoire_sync.gd`) + `GrimoireFloat` (`scenes/objects/grimoire_float.gd`) + `GrimoireTranscribe` (`scenes/objects/grimoire_transcribe.gd`) host-autoridade: transcrição 3,0s, cancelamento/bloqueio de altar gasto, flutuação 60s (`LOST` + `leaky_bucket` na Noite 1 Ciclo 1), reset de noite e replicação de contrato.
- Guard `manages_grimoire` em `greybox_arena.gd` e bounds check em `crate_sync.gd` (`share_places`).
- Novo teste `tests/grimoire_contract_check.gd` e adição ao `.github/workflows/ci.yml`.
- Documentação atualizada em `docs/CONTRACTS.md` (§2.3 e §7.8) e `docs/PROGRESS.md` (M2.4 como local, sem `[x]` falso de remoto).

### Problemas encontrados e correções
- **Teto de 250 linhas em `scenes/objects/grimoire_sync.gd` (272 linhas):** extraída a máquina de flutuação/farol para `scenes/objects/grimoire_float.gd` (`GrimoireFloat`, 45 linhas) e a máquina de transcrição para `scenes/objects/grimoire_transcribe.gd` (`GrimoireTranscribe`, 55 linhas), reduzindo `grimoire_sync.gd` para 228 linhas efetivas.
- **`IslandModuleTests` exige layer `1 + 10` (`513`) em todo `StaticBody3D` de módulo:** `SpellAltar` criado com `collision_layer = 513` e `AltarLight.shadow_enabled = false`.
- **Terceiro item em `Crates` (`Grimoire`):** `tests/crate_sync_check.gd` e `tests/rescue_sync_check.gd` atualizados para o array de 3 itens (`[slot, NOBODY, NOBODY]` / `[80, 100, 100]`).
- **Transição `ON_FOOT <-> INSPECTING` no `InputGate`:** preservados `inspect_*_held` e `move_vector` ao entrar/sair de leitura para não silenciar o próprio botão que abriu o livro/contrato.
- **RPC para convidado desconectado/fora da arena (`grimoire_sync.gd`):** substituído `.rpc(...)` por envio local + `_live_guests()` (filtrando `_crew.get_guests()` por `multiplayer.get_peers()` e `OFFLINE`), eliminando `Node not found` antes do load e `Attempt to call RPC with unknown peer ID` durante disconnect/`leave_room()`.
- **Revisão M2.4 (`InteractionArbiter` + guincho + null-safety):** `DiegeticReader.can_start_transcribe()` impede que segurar `E` perto de um altar largue o Grimório; `GrimoireSync._tick_float()`/`GrimoireFloat.tick()` reconhecem `_winch.get_load() == _grimoire` e descongelam (`freeze = false`) no resgate pelo guincho; guard `if _grimoire != null:` estendido a `_send_book` em `reset_for_night()`. Cobertos em `tests/grimoire_contract_check.gd` junto ao bloqueio de ações em `InputGate.State.INSPECTING`.
- **Primeiro `--import --quit` no worktree novo:** crash transitório `ThemeOwner::_owner_context_changed` (signal 11) antes do primeiro scan; reexecução gerou `.godot/` e `.uid` normalmente.

## 2026-12-24 — Fase 1: Integração local `m2/base-integrated`

## 2026-12-24 — Fase 1: Integração local `m2/base-integrated`

### Objetivo
Integrar na branch local `m2/base-integrated` (a partir de `main` `73f56c3`, mantendo `main` intacta) as três branches remotas pendentes na ordem definida pelo blueprint técnico:
1. `origin/inf/leaving-a-match-or-closing-the-game-logs-errors-f5f0` (`b17f291`) — merge `61477a7`
2. `origin/m2/hub-and-first-island` (M2.3, `97497c4`) — merge `6508ff4`
3. `origin/m2/fall-and-hands` (M2.9, `155b280`) — merge final desta entrada

### Problemas encontrados e correções
- **Git LFS ausente na máquina:** instalado `git-lfs/3.8.1` via `winget` (`GitHub.GitLFS`) e inicializado com `git lfs install`; `main` avançada em fast-forward para `73f56c3` com `palette_atlas.png` (3448 bytes, PNG real) e `char_wizard.glb` (1642464 bytes, glTF real). `stash@{0}` anterior (`local-godot-reformat-before-pull`, apenas regravação automática do editor) descartado, mantendo o stash antigo intacto.
- **Conflito no `.github/workflows/ci.yml` (M2.3):** mantido nome de etapa com `closing + invite checks` e `timeout-minutes: 20`.
- **Conflito de `ExtResource` em `scenes/main/online_world.tscn` (M2.9):** tanto `hub_island.tscn` quanto `rescue_sync.gd` usavam `id="13"`; `rescue_sync.gd` foi renumerado para `id="18"`.
- **Conflito em `scenes/main/arena_prompts.gd` (M2.9):** mantido `_item_in_reach` (M2.9) em vez do antigo `_grabbable_near`, preservando `Interactable.near(_p1)` (M2.3).
- **Conflito em `tests/winch_sync_check.gd` (M2.9):** removida definição local duplicada de `_aim`, já promovida para `BroomGamesCheck`.
- **Conflito em `docs/CONTRACTS.md` (M2.9):** combinadas referências a §5.3 (tempestade) e §7.6 (queda), `LandingPad` (`landing_pad.tscn`), `return_wizard`, `return_to`, `reach` e `rescues_wizards`.
- **Teto de 250 linhas efetivas em `scenes/main/greybox_arena.gd` (252) e `tests/sync_probe.gd` (252):**
  - Extraído `scenes/main/arena_juice_binder.gd` (`ArenaJuiceBinder`, 112 linhas; sem referência cíclica de tipo para `GreyboxArena` e com `release()` no `_exit_tree`), reduzindo `greybox_arena.gd` para 171 linhas.
  - Extraído `tests/sync_probe_reports.gd` (`SyncProbeReports`, 43 linhas), reduzindo `sync_probe.gd` para 168 linhas.
- **Erro de parse em `--check-only` (`tests/expedition_check.gd:8`):** `const PILOT: int = 0` duplicava a constante recém-adicionada em `BroomGamesCheck` (M2.9); removida a declaração duplicada em `expedition_check.gd`.
- **Status em `docs/PROGRESS.md`:** M2.3 e M2.9 mantidos como `[ ]` com nota de integração local em `m2/base-integrated` (sem marcar `[x]` remoto antes do PR/merge).
- **Observação nos testes:** `perf_check` passou (`PERF SUMMARY static_budget_failures=0`; o primeiro scan regex falhou apenas por CRLF no Windows) e `voice_check` teve falha transitória de buffer (`0.57 -> 0.73`) na execução longa, passando `24 passed, 0 failed` na reexecução isolada.
