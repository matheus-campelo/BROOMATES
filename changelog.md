# Changelog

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
