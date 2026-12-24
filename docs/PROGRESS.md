# PROGRESSO E BACKLOG DE MÓDULOS — BROOMMATES

Rastreador oficial de implementação módulo a módulo (**1 módulo = 1 branch = 1 PR**).
Referências obrigatórias: [`docs/GDD.md`](GDD.md) (v3.2) · [`docs/CONTRACTS.md`](CONTRACTS.md) · [`docs/ART_DIRECTION.md`](ART_DIRECTION.md) · [`docs/DEPENDENCIES.md`](DEPENDENCIES.md) · [`AGENTS.md`](../AGENTS.md).

> **Instrução para agentes de IA:** Antes de iniciar uma tarefa, verifique qual é o próximo item `[ ]` na sequência do marco atual. Trabalhe apenas naquele módulo, use o nome de branch sugerido, declare a árvore de nós antes de codar, atualize `docs/CONTRACTS.md` se criar contratos novos e marque o item como `[x]` no próprio PR. Não pule itens nem junte dois itens no mesmo PR: se um item parecer grande demais, proponha o fatiamento neste arquivo num PR `chore/` antes de implementar.
>
> **Definition of Done (todo item):** CI verde · nenhum erro/warning novo no console do Godot 4.7.2-stable · contratos novos registrados em `docs/CONTRACTS.md` · item marcado `[x]` · PR descreve como testar manualmente em ≤5 passos.

> **Objetivo e ordem (decisão do Matheus, 22/12/2026):** a ideia é ter um **jogo pronto para testar com os amigos**; se for divertido, ajustamos para tornar comercial. Marco principal = fim do **M3** (jogo jogável completo) + **gate de diversão** no playtest com amigos. O **M4 inteiro é fase comercial condicionada** a esse gate — só entra se o playtest aprovar a diversão. Página Steam, cápsula e calendário Witch Fest → Next Fest **não são compromisso de data**: são decisão posterior ao gate (datas mantidas como referência condicional).

---

## Setup Inicial

- [x] **S0.1 — Estrutura do repositório, GDD v3.1, AGENTS.md e higiene Git/LFS** (`chore/repo-setup`, PR #1)
- [x] **S0.2 — CI headless Godot 4.3, `docs/CONTRACTS.md` e `docs/PROGRESS.md`** (`chore/ai-workflow-ci`, PR #2)
- [x] **S0.3 — Prontidão ponta a ponta para IA** (`chore/s0-3-ai-readiness`)
  - Input map (teclado/mouse/**gamepad**) e nomes de collision layer codificados no `project.godot`; cena principal mínima `scenes/main/game_world.tscn` (o M0.1 a expande); versão do Godot pinada em **4.3-stable** em todos os docs.
  - Backlog M1–M4 detalhado no padrão do M0 (arquivos + critério de pronto), itens grandes fatiados.
  - Contratos novos em `docs/CONTRACTS.md`: rede/RPC e autoridade (§7), save/persistência (§8), addons/dependências (§9 + `docs/DEPENDENCIES.md`), pipeline de assets (§10), export/build (§11).
  - Pronto quando: projeto abre e roda headless no Godot 4.3-stable sem erros, CI verde.
- [x] **S0.4 — Ajustes da revisão externa do S0.3** (`chore/s0-4-review-fixes`)
  - Ações `camera_*` (stick direito) no `project.godot`; `SaveManager` registrado na tabela de autoloads (`docs/CONTRACTS.md` §5); puzzles cooperativos do GDD §4.4 ganham item próprio (M3.10); objeto compartilhado do gate M1 explicitado no M1.4 e `main_menu.tscn` no M1.1.
- [x] **S0.5 — Bump da engine para Godot 4.5.2-stable** (`chore/bump-godot-4.5.2`)
  - O GDD exige tonemap AgX, inexistente no 4.3 (só Linear/Reinhard/Filmic/ACES); pin subiu de 4.3-stable para **4.5.2-stable** antes do M0.1, com CI, `project.godot` e docs atualizados e `*.uid` versionado no `.gitattributes`.
- [x] **S0.6 — Bump da engine para Godot 4.7.2-stable** (`chore/bump-godot-4.7.2`)
  - A linha 4.5 atingiu EOL em 10/12/2026; pin subiu de 4.5.2-stable para **4.7.2-stable** (suporte integral, Jolt padrão, D3D12 no Windows) antes de reabrir o M0.1, para os `.tres`/`.tscn` nascerem já na versão vigente. GodotSteam 4.24 confirmado com builds para 4.7.2 (Windows+Linux) e licença customizada desde a 4.20 registrada em `docs/DEPENDENCIES.md`.
- [x] **S0.7 — Bíblia visual (`docs/ART_DIRECTION.md`), Look-Dev/Áudio no M2 e M4 fatiado em 10 entregas** (`chore/robust-m2-m4-plan`)
  - Adicionados `docs/ART_DIRECTION.md` (*RV There Yet? × YAPYAP* em Stylized Toy PBR, sem *toon outline* preto global), `M2.7` (Look-Dev Slice sem bloquear o M3), `M2.8` (fundação `AudioManager` + Bus Layout + SFX CC0), `M4.1`–`M4.10` com critérios numéricos e contratos de ossos/luzes/draw calls/VRAM/Shader Baker em `docs/CONTRACTS.md` §10–§11.
- [x] **S0.8 — Arte por IA/modelos gratuitos (sem arte humana) + M2.7 destrinchado** (`chore/s0-8-ai-art-and-m27-split`)
  - Decisão do Matheus em 22/12/2026 revertendo a política da v3.2: arte 3D/texturas/animações/cápsula/UI/SFX gerados por IA ou derivados de modelos gratuitos modificados por IA, com divulgação no Steam, licença comercial (CC0/CC-BY ou equivalente) registrada em `docs/DEPENDENCIES.md` e proibição de imitar IP de terceiros (GDD §0.2 item 9). `M2.7` fatiado em `M2.7a`–`M2.7e` (1 PR cada); `M4.1`–`M4.5`/`M4.10` ajustados para produção por IA/modelos gratuitos. **Reenquadramento de objetivo (22/12/2026):** marco principal = jogo jogável completo para playtest com amigos (fim do M3, gate de diversão); M4 é fase comercial **condicionada** a esse gate. GATE M2 reposicionado logo após o M2.6; números duros deduplicados (só em `docs/CONTRACTS.md` §10–§11); coerência visual no M4.6; M4.1 fatiado (rig/animação por IA é elo fraco).
- [x] **S0.9 — Lembretes de contexto para agentes (addons candidatos, referências e higiene de docs)** (`chore/s0-9-agent-reminders`)
  - Registrados candidatos *plug-and-play* (`two-voip-godot-4`, `netfox`, `tile-run-instances`, `tube`, `steam-multiplayer-peer`, `godot_debug_draw_3d`, `Godot-Game-Template`), referências arquiteturais (`Friendslop-Template` / `AndrooDev`) e descartes explícitos (`limboai`, `dungeon-crawler-3d`, `phantom-camera`) em `docs/DEPENDENCIES.md`; lembretes operacionais ancorados em `M0.4`, `M1.1`–`M1.6` e `M4.1`; corrigidos linha `11` duplicada em `docs/GDD.md` §0.2 e recuo de `- Pronto quando:` em `M4.2`–`M4.5`.

---

## M0 — Vassoura divertida? *(offline, greybox)*

- [x] **M0.1 — `WorldEnvironment` e materiais base toy** · branch: `m0/world-environment`
  - Arquivos: `assets/environments/base_world_env.tres`, `assets/environments/base_world_env_low.tres` (preset baixo), `assets/materials/toy_matte_base.tres`, `scenes/main/graphics_preset.gd` (troca de preset, `-- --preset=low`), expansão de `scenes/main/game_world.tscn` (piso greybox + luz `#FFF1D6` + AgX + SSAO + preset baixo sem SSAO/fog volumétrica)
  - Pronto quando: cena abre limpa no Godot 4.7.2-stable com leitura visual toy quente e CI verde.
- [x] **M0.2 — Mago em 3ª pessoa (`wizard_player`) + tombo + acessórios soltos** · branch: `m0/wizard-player`
  - Arquivos: `scenes/player/wizard_player.tscn`, `scenes/player/wizard_player.gd`, `scenes/player/third_person_camera.gd`, `scenes/player/player_hands.gd`, `scenes/player/player_hud.gd`, `scenes/player/detached_prop.tscn`, `scenes/player/detached_prop.gd`, `scenes/main/tumble_test_pad.gd`, `tests/run_tests.gd`, integração em `scenes/main/game_world.tscn` (com `.gd.uid` versionados)
  - Pronto quando: locomoção `CharacterBody3D`, câmera 3ª pessoa (sem FPS), agarrar/arremessar básico e tombo animado (1,2–2,0s) soltando chapéu e barba como `RigidBody3D`. Input só pelas ações canônicas de `docs/CONTRACTS.md` §2 (teclado/mouse e gamepad).
- [x] **M0.3 — Vassoura compartilhada (`broom`) com 2 controles locais** · branch: `m0/broom-controller`
  - Arquivos: `scenes/vehicles/broom.tscn`, `scenes/vehicles/broom.gd`, `data/brooms/apprentice_broom.tres`, `data/brooms/broom_data.gd`, cena de teste `scenes/vehicles/broom_test.tscn` (+ `broom_test.gd`, sem invadir a arena do M0.4), testes `tests/broom_test_suite.gd` chamados por `tests/run_tests.gd` (com `.gd.uid` versionados). **Emenda (auditoria de escopo):** `broom.gd` e embarque/assento (`scenes/player/seat_controller.gd` + estado `SEATED` em `wizard_player.gd`/`.tscn`) entram neste PR — sem embarque o M0.4 é impossível; inclui o fix da `CapsuleShape3D` compartilhada entre instâncias do mago
  - Pronto quando: `RigidBody3D` com auto-estabilização, ações locais `p1_*`/`p2_*` já codificadas no `project.godot` (teclado dividido ou 2 gamepads), efeito de peso da carga e âncora automática ao pousar.
  - Implementado: divisão de grupo de 2 do GDD §3.2 (Assento 1/p1 = direção yaw/roll + Turbo; Assento 2/p2 = altitude com hover + freio/âncora manual em `p2_winch` no M0, guincho volta no M1.4), deriva lenta constante + turbo (sem eixo de thrust no split), embarque/desembarque com a vassoura ancorada travando no assento, auto-estabilização que autonivela sem espiral, peso = casco + tripulação + carga (carga lateral entorta, carga pesada sobe/acelera/gira menos), âncora automática ao pousar devagar e decolagem segurando altitude para cima. Contratos em `docs/CONTRACTS.md` §2.2/§4/§4.1.
- [x] **M0.4 — Arena de greybox M0 integrada** · branch: `m0/greybox-playground`
  - Arquivos: integração em `scenes/main/game_world.tscn` com obstáculos, anéis de teste e abismo com retorno seguro; `scenes/main/greybox_arena.gd` (spawns P1/P2, pad de pouso/`BroomSpawnPoint` para o M0.3, retorno do abismo e rede fora dos limites); testes em `tests/greybox_arena_tests.gd` chamados por `tests/run_tests.gd`; contrato em `docs/CONTRACTS.md` §12. `ReferenceBarrel`/`ReferenceBall` agora usam `CylinderShape3D`/`SphereShape3D` (lembrete do M0.1 cumprido).
  - Pronto quando: 2 jogadores locais conseguem embarcar, pilotar, derrubar chapéu e pousar sem erros no console. A arena está pronta para isso (spawns, pad, anéis, obstáculos, abismo com retorno); falta apenas instanciar `broom.tscn` no `BroomSpawnPoint` de `game_world.tscn` para fechar o playtest do **GATE M0**. **Lacuna explícita (não fingir):** o 2º mago (`WizardPlayerP2`, `accepts_local_input=false`) está presente no spawn com física/tombo/retorno, mas **não tem input a pé nem câmera próprios** — o desenho do gate é 2 pessoas dividindo os eixos `p1_*`/`p2_*` da vassoura numa tela só (câmera do P1); input a pé do P2/câmera dividida exigiriam arquitetura nova fora do M0.4 (o `player_input.gd` em rede é o M1.2). Placas diegéticas na arena explicam decolagem/anéis/abismo/tombo para o gate de ≤60s.
- [x] **M0.5 — Mago game-ready + animações procedurais (antecipação do M4.1a + base do M4.1b)** · branch: `m0/wizard-model-animations`
  - Decisão do Matheus (23/12/2026): substituir o greybox do mago já no M0, sem esperar o M4. Arquivos: `assets/models/char_wizard.glb` (+ `.import`), `scenes/player/wizard_visual.gd`, `scenes/player/wizard_animator.gd`, `scenes/player/wizard_animations.gd`, `scenes/player/wizard_palette.gd`, integração em `wizard_player.tscn/.gd` e `detached_prop.gd`, testes em `tests/wizard_visual_tests.gd` (chamados por `tests/run_tests.gd`).
  - Modelo: 17.870 tris, 12 meshes nomeadas, atlas 1024² embutido, 2 materiais, rig de 18 ossos + sockets `HatBone`/`BeardBone`/`HandR`/`HandL`/`HeadBone`, 2,02 m com chapéu (cabeça ~1,47 m), pivô na base, frente `-Z`, **zero animações embutidas**. Cápsula r=0,35 h=1,6 do M0.2 mantida (chapéu vaza acima, colisão ignora chapéu; braços ±0,71 m e barba z=-0,42 podem atravessar parede visualmente — aceito no M0). `HeadAnchor` y=1,19, `NameLabel` y=2,22. Bug latente corrigido: cápsula duplicada por instância (agachar não vaza p/ o 2º mago do M0.4).
  - Animações procedurais em código (keyframes de ossos gerados em `WizardAnimations`, `AnimationPlayer` com blending 0,18 s e `RESET`): `idle`, `walk`, `run`, `crouch_idle`, `crouch_walk`, `jump`, `fall`, `carry_light_idle/walk`, `carry_heavy_idle/walk`, `tumble` (escalado p/ 1,2–2,0 s, junto do tween do VisualRoot) e `pickup` (recolher/agarrar). Chapéu/barba do tombo são as peças reais do modelo (mesh escondida + `DetachedProp` com cópia não-skinned, esfera r=0,38/0,26 por slot). Variantes P1–P4 por remapeamento de matiz do atlas em runtime (`color_variant` 0–3), sem binário novo.
  - **Passe de vida na animação (23/12/2026, feedback do Matheus: movimento travado, estrela parada, braço esticado):** camada aditiva de 3 `SkeletonModifier3D` (respiração/sway/troca de peso/cabeça vagando; springs com lag/overshoot em chapéu+estrela e barba + lag do manto; cotovelo vivo/follow-through/tremor no pesado) via `WizardLifeRig`, tuning em `data/animation/wizard_life.tres`; transições com blends por par, novas `land`/`land_hard` (absorção de pouso) e `sit_idle` (sentado vivo na vassoura, feed `seated` ligado no rebase sobre o M0.3 (SEATED → `sit_idle`)). Vídeo `BROOMMATES_animacao_vida.mp4`.
  - **Pendência de binário:** o GLB (e o PNG do atlas extraído no import) sobe via Git LFS; enquanto não estiver na branch, `WizardVisual` monta o greybox do M0.2 em código e o CI segue verde (58 testes sem GLB / 74 com GLB). **Não mergear antes do GLB entrar na branch via LFS.**
- [ ] **GATE M0 (Playtest humano — Go/No-Go):** 2 pessoas pilotam por 5 min sem tutorial longo e riem. Se frustrar ou exigir >60s de explicação, pivotar controle antes do M1.

---

## M1 — Rede + voz

- [ ] **M1.1 — `NetworkManager` (ENet LAN + lobby host/join)** · branch: `m1/network-manager`
  - Arquivos: `autoload/network_manager.gd`, `scenes/main/main_menu.tscn`, `scenes/main/lobby.tscn`
  - Pronto quando: menu principal leva ao lobby; host cria sala, cliente entra por IP na LAN, sinais canônicos de `docs/CONTRACTS.md` §5 disparam, e desconexão do cliente não derruba o host. Transporte atrás de interface (ENet hoje, Steam no M1.6) conforme §7. **Lembrete (`docs/DEPENDENCIES.md`):** avaliar `tile-run-instances` (dev-only) e `godot-tube/tube` (opcional para playtest pré-Steam atrás de NAT).
- [ ] **M1.2 — Sincronização de 4 magos + `player_input.gd`** · branch: `m1/player-sync`
  - Arquivos: `scenes/player/player_input.gd`, replicação em `scenes/player/wizard_player.tscn` (`MultiplayerSpawner`/`MultiplayerSynchronizer`)
  - Pronto quando: 4 instâncias veem os 4 magos se movendo com predição local só do próprio personagem; input de cliente nunca move corpo alheio (autoridade §7). **Lembrete (`docs/DEPENDENCIES.md`):** avaliar `foxssake/netfox` e adaptar padrão `HandshakeSpawner` (cliente só recebe spawns após carregar a cena).
- [ ] **M1.3 — Vassoura host-autoridade + assentos dinâmicos (2–4)** · branch: `m1/broom-network`
  - Arquivos: replicação em `scenes/vehicles/broom.tscn`, tabela de assentos do GDD §3.2 como dados
  - Pronto quando: grupo de 2, 3 e 4 embarca com a divisão de eixos/verbos da tabela; passageiros travados no assento; clientes interpolam a vassoura sem jitter grave em LAN. **Lembrete (`docs/DEPENDENCIES.md`):** avaliar `TickInterpolator` do `foxssake/netfox` para interpolação suave da vassoura nos clientes.
- [ ] **M1.4 — Guincho de corda falsa (`winch.tscn`, linha visual + mola) + objeto compartilhado + Modo Guindaste/Buzina Arcana** · branch: `m1/winch-spring`
  - Arquivos: `scenes/vehicles/winch.tscn`, `scenes/vehicles/winch.gd`, `scenes/objects/shared_crate.tscn` (caixa física rebocável/carregável — o "1 objeto compartilhado" do gate M1 no GDD §9; o `loot_item` completo vem no M2.6)
  - Pronto quando: operador dispara, engata alvo da layer `winch_target`, reboca com força de mola simulada no host; a caixa compartilhada é vista igual por todos os clientes (host-autoridade, interpolação); nenhuma cadeia física segmentada. **Modo Guindaste** (hover estabilizado sobre claraboias + içamento pelo teto) e **Buzina Arcana** entram aqui, junto do guincho — nunca no M0 (gate do M0 intocado).
- [ ] **M1.5 — Spike de VoIP por proximidade** · branch: `m1/voice-spike`
  - Arquivos: `scenes/voice/proximity_voice.gd`, decisão registrada em `docs/DEPENDENCIES.md`
  - Pronto quando: relatório curto no PR com latência/qualidade medidas em 2 redes diferentes. **Ir direto no candidato primário `goatchurchprime/two-voip-godot-4` (MIT, Opus+RNNoise+RMS, `docs/DEPENDENCIES.md`) antes de cogitar VoIP cru.** **VoIP espacial é inegociável (GDD v3.2 §0.2):** sem plano B Discord. Inclui **barba/chapéu vibrando com o RMS do microfone** (GDD §3.6).
- [ ] **M1.6 — Camada Steam P2P/relay** · branch: `m1/steam-p2p`
  - Arquivos: addon vendorizado conforme `docs/CONTRACTS.md` §9, transporte Steam atrás da interface do M1.1
  - Pronto quando: 4 instâncias em redes diferentes (NAT real) conectam via Steam relay sem abrir porta; ENet continua funcionando para dev LAN. **Obrigatório antes de qualquer playtest externo.** **Lembrete (`docs/DEPENDENCIES.md`):** comparar `expressobits/steam-multiplayer-peer` (MIT, testar no `4.7.2-stable`) vs. GodotSteam `4.24` (auditar licença customizada pós-4.20).
- [ ] **M1.7 — Desconexão, rejoin e fim de sessão** · branch: `m1/disconnect-rejoin`
  - Arquivos: tratamento em `autoload/network_manager.gd`, UI mínima de erro/reconexão
  - Pronto quando: cliente que cai volta para o assento dele na mesma noite; host que cai encerra a sessão com mensagem clara (sem host migration no MVP, §7).
- [ ] **GATE M1 (Playtest humano — Go/No-Go):** 4 instâncias em redes diferentes voam sem jitter grave e se ouvem por proximidade. VoIP espacial funcionando é critério do gate, não opcional.

---

## M2 — Loop completo

- [ ] **M2.1 — `GameManager` + `EconomyManager` + testes de lógica pura** · branch: `m2/core-managers`
  - Arquivos: `autoload/game_manager.gd`, `autoload/economy_manager.gd`, `tests/run_tests.gd`
  - Pronto quando: ciclo de 3 noites, cota escalada por grupo (Ciclo 1: 900/1.150/1.300 p/ 2/3/4 jogadores), Taxa de Vistoria (0/100/200/320) e resgate escalonado (60/75/90/110) como dados, sinergias v3.2 (Tomo Comum 1,0 / **Edição Pura 1,65** / **Fusão Anômala 1,35** — 3 cópias iguais = 231 > 210), página arrancada com **escolha de qual cópia arrancar** e custo exibido (teto 2 equipadas) e valor decrescente de cópias (100/60/40%) cobertos por testes headless verdes no CI. Números são hipótese a recalibrar com telemetria no M3.11.
- [ ] **M2.2 — Save/persistência local** · branch: `m2/save-system`
  - Arquivos: `autoload/save_manager.gd` (schema em `docs/CONTRACTS.md` §8)
  - Pronto quando: saldo, páginas guardadas, cosméticos e upgrades sobrevivem a fechar/abrir o jogo; save corrompido ou de versão antiga não trava o boot (fallback + backup).
- [ ] **M2.3 — Ilha-Base (`hub_island.tscn`) e 1 ilha fixa manual** · branch: `m2/hub-and-first-island`
  - Arquivos: `scenes/world/hub_island.tscn`, `scenes/world/modules/module_01_*.tscn` (primeiro módulo manual)
  - Pronto quando: grupo spawna na Ilha-Base, voa até a ilha, pousa com âncora automática e volta; travessia de 45–60s com anéis de corrente. Ilha-Base também é o **Treino Livre solo** (vassoura simplificada de piloto único + alvos de guincho + atalho de convite; expedições seguem co-op 2–4). Lore diegética da A.R.C.A./F.I.E.S. Arcano entra como texto/props baratos aqui e no M3 (GDD §1.2.1).
- [ ] **M2.4 — Grimório, Contrato diegético e Altar de transcrição** · branch: `m2/grimoire-contract`
  - Arquivos: `scenes/objects/grimoire.tscn`, `scenes/objects/guild_contract.tscn`, `scenes/objects/spell_altar.tscn`
  - Pronto quando: transcrição canaliza 3s com luz/som, 1 por altar por noite (altar apaga), leitura diegética sem pausar e sem menu em tela cheia; Grimório caído flutua 60s com farol.
- [ ] **M2.5 — 3 magias (Empurrão, Swap, Levitação) + `SpellData`** · branch: `m2/spells-core`
  - Arquivos: `data/spells/spell_data.gd`, 3 `.tres`, efeitos em `scenes/objects/spells/`
  - Pronto quando: cada magia funciona em rede com autoridade do host, cargas/cooldown do GDD §3.4 e fogo amigo físico ativo.
- [ ] **M2.6 — Itens frágeis, sucata comum (15–45) e apuração da noite** · branch: `m2/loot-and-economy`
  - Arquivos: `data/items/item_data.gd`, `scenes/objects/loot_item.tscn`, fluxo de venda/upgrade na Ilha-Base
  - Pronto quando: dano por impacto >4 m/s, venda com sinergia (com escolha de cópia na Página Arrancada e custo na Balança), compra de upgrade de vassoura, **carimbos burocráticos de fim de noite** no Contrato (GDD §3.6) e entrada no Ciclo 2 sem ajuda do dev.
- [ ] **GATE M2 (Playtest humano — Go/No-Go):** Grupo sai, voa, grava magia, volta, vende, guarda página, compra upgrade e entra no Ciclo 2 sem ajuda do dev.
- [ ] **M2.7 — Look-Dev Slice & Biblioteca de Materiais/VFX Base** *(destrinchado no S0.8 em M2.7a–M2.7e, sequenciais, 1 PR cada; não bloqueia o M3; modelos finais por IA/gratuitos entram *drop-in* no M4)*
  - [ ] **M2.7a — Paleta, atlas e triplanar** · branch: `m2/lookdev-palette`
    - Arquivos: `assets/materials/palette_atlas.png` (512² ou 1024², 4 famílias da `docs/ART_DIRECTION.md` §2), `assets/materials/triplanar_noise.tres` (projeção triplanar + `FastNoiseLite` sutil), material base toy apontando para o atlas.
    - Pronto quando: props de referência e piso do greybox usam atlas/triplanar sem *bleeding* de mipmap visível a 25 m, `roughness` 0,70–0,92 e screenshot de conferência no PR.
  - [ ] **M2.7b — Materiais especiais + clima frio** · branch: `m2/lookdev-materials`
    - Arquivos: `assets/materials/emissive_arcane.tres`, `assets/materials/glass_stylized.tres`, `assets/materials/acid_puddle.tres`, `assets/environments/cold_storage_env.tres` (Mood C da `docs/ART_DIRECTION.md` §3).
    - Pronto quando: os 3 materiais aplicados a props de teste legíveis sob AgX (glow contido, sem estourar), `cold_storage_env` alternável na cena de teste e preset baixo preserva a leitura.
  - [ ] **M2.7c — VFX base de impacto/tombo** · branch: `m2/vfx-base`
    - Arquivos: `scenes/vfx/vfx_dust_puff.tscn`, `scenes/vfx/vfx_fragile_impact.tscn`, `scenes/vfx/vfx_tumble_stars.tscn` (+ utilitário comum de disparo/`one_shot` se necessário).
    - Pronto quando: poeira em corrida/pouso/tombo, faíscas em impacto frágil >4 m/s e estrelas no tombo disparam pelos eventos existentes, sem custo perceptível de frame (≥60 fps no preset médio).
  - [ ] **M2.7d — VFX vassoura/altar + squash & camera trauma** · branch: `m2/vfx-broom-altar`
    - Arquivos: `scenes/vfx/vfx_broom_turbo.tscn`, `scenes/vfx/vfx_altar_channel.tscn`, utilitários de *squash & stretch* (salto/pouso) e *camera trauma* com toggle em `user://settings.cfg`.
    - Pronto quando: turbo e canalização de 3s do altar com VFX legível em clipe, squash sutil sem quebrar colisão, trauma proporcional ao impacto e desligável (acessibilidade).
  - [ ] **M2.7e — Golden Corner + screenshots de referência** · branch: `m2/lookdev-golden-corner`
    - Arquivos: aplicação de M2.7a–M2.7d no cais da Ilha-Base + `module_01` + mago + vassoura (cena de referência, sem tocar colisores/`module_connectors`).
    - Pronto quando: 2 climas de iluminação (Mood A/B) aprovados em **3 screenshots de referência** no padrão *RV There Yet? × YAPYAP* (`docs/ART_DIRECTION.md`), ≥60 fps no Godot 4.7.2-stable e checklist visual registrado no PR.
- [ ] **M2.8 — Fundação de Áudio (`AudioManager` + Bus Layout + SFX base CC0)** · branch: `m2/audio-foundation`
  - Arquivos: `autoload/audio_manager.gd`, `assets/audio/default_bus_layout.tres` (`Master`, `SFX`, `Ambience`, `Voice`, `UI`), 6–8 SFX essenciais CC0 registrados em `docs/DEPENDENCIES.md` (tombo, chapéu quicando, buzina, impacto frágil >4 m/s, mola, transcrição, salto/pouso).
  - Pronto quando: pool de `AudioStreamPlayer3D` funciona via `AudioManager` sem *clipping* nos playtests do M2/M3; passe final de áudio, reverb por módulo e legendas completas seguem no `M4.7`.

---

## M3 — Variedade e economia

- [ ] **M3.1 — Gerador determinístico por seed + BFS (sem módulos novos)** · branch: `m3/island-generator`
  - Arquivos: `scenes/world/island_generator.gd`, testes de determinismo em `tests/run_tests.gd`
  - Pronto quando: mesma seed = mesma ilha em todos os clientes (só o inteiro trafega), conectividade validada por BFS, seed inválida incrementa sozinha; teste headless cobre 100 seeds sem ilha desconectada.
- [ ] **M3.2 — Módulos do supermercado 1–5** · branch: `m3/modules-batch-1`
  - Arquivos: 5 cenas em `scenes/world/modules/` com conectores `Marker3D` no grupo `module_connectors`
  - Pronto quando: módulos encaixam no gerador, respeitam layers/grupos de `docs/CONTRACTS.md` e o pipeline de assets (§10).
- [ ] **M3.3 — Módulos do supermercado 6–10** · branch: `m3/modules-batch-2`
  - Arquivos: 5 cenas restantes em `scenes/world/modules/`
  - Pronto quando: os 10 módulos do GDD geram ilhas variadas sem repetir layout em seeds vizinhas.
- [ ] **M3.4 — Modificadores de rota (`RouteModifierData`)** · branch: `m3/route-modifiers`
  - Arquivos: `data/modifiers/route_modifier_data.gd`, `.tres` dos modificadores do GDD
  - Pronto quando: modificador sorteado por rota altera loot/vento/eventos conforme schema §4, igual em todos os clientes.
- [ ] **M3.5 — 4ª magia: Ímã Caótico** · branch: `m3/magnet-spell`
  - Arquivos: `data/spells/` (`.tres`), efeito consultando layer `metal_magnetic`
  - Pronto quando: puxa loot metálico, carrinhos e minas num raio de 10m com autoridade do host.
- [ ] **M3.6 — `NoiseSystem` + `BaseEnemy`** · branch: `m3/noise-and-enemy-base`
  - Arquivos: `autoload/noise_system.gd`, `scenes/enemies/base_enemy.tscn`
  - Pronto quando: pulsos de ruído com os raios do GDD (buzina 25m, quebra 15m, registradora 12m, torradeira/transcrição 10m, corrida 6m) chegam ao grupo `noise_listeners`; teste headless cobre alcance e atenuação.
- [ ] **M3.7 — Pombo Mutante + Fiscal da Guilda** · branch: `m3/pigeon-and-inspector`
  - Arquivos: `scenes/enemies/variants/` (2 cenas derivadas de `base_enemy.tscn`)
  - Pronto quando: Pombo rouba chapéu/barba soltos; Fiscal patrulha e reage a ruído via `NoiseSystem` (percepção auditiva formal, não script solto).
- [ ] **M3.8 — Manequim de Vitrine + Sombra de Fenda** · branch: `m3/mannequin-and-shadow`
  - Arquivos: `scenes/enemies/variants/` (2 cenas)
  - Pronto quando: Manequim congela só por LOS da cabeça do mago (raycast layers 1/6/10, nunca frustum da câmera); Sombra encerra a noite ao expirar o timer.
- [ ] **M3.9 — 3 armadilhas (Ventilador, Mina de Mola, Esteira)** · branch: `m3/traps`
  - Arquivos: `scenes/traps/` (3 cenas)
  - Pronto quando: cada armadilha afeta magos, chapéus e loot conforme matriz de colisão §1, sincronizada pelo host.
- [ ] **M3.10 — 2 puzzles cooperativos do MVP (GDD §4.4)** · branch: `m3/coop-puzzles`
  - Arquivos: `scenes/traps/weight_plate_door.tscn` (placas de peso + porta temporizada), `scenes/traps/launch_seesaw.tscn` (gangorra de lançamento)
  - Pronto quando: placas respondem a magos e a loot pesado empilhado, porta fecha no timer sincronizado pelo host; gangorra arremessa o colega até o altar elevado com física do host e leitura cômica (sem dano letal).
- [ ] **M3.11 — Customização chapéu/barba + telemetria de economia + Expedição Diária (seed)** · branch: `m3/cosmetics-and-telemetry`
  - Arquivos: `data/cosmetics/cosmetic_data.gd`, registro local de métricas de sessão (sem envio externo)
  - Pronto quando: cosméticos persistem no save (§8), voam no tombo e podem ser roubados; telemetria local registra receita/noite **separando duplas/trios/quartetos** para recalibração da cota v3.2 (meta 65–75% de aprovação no Ciclo 1); **Expedição Diária da A.R.C.A.** com seed global por data UTC no Mapa Estelar (placar Steam é item separado/opcional no M4, não bloqueia). Rádio Fenda FM + post-its do Barnabé como camada diegética barata (GDD §1.2.1).
- [ ] **GATE M3 (Playtest humano — Go/No-Go):** Mesma seed = mesma ilha em todos; sessão de 30 min gera comédia orgânica e 1 susto; Ciclo 1 pago por 65–75% dos grupos.
- [ ] **GATE DE DIVERSÃO (playtest com amigos — marco principal):** jogo jogável completo testado com amigos sem ajuda do dev; pergunta única: **é divertido a ponto de querer jogar de novo e mostrar pra outros?** Se sim, abre o M4 (fase comercial). Se não, itera-se no M3/loop antes de qualquer gasto comercial (página, cápsula, festivais).

---

## M4 — Fase comercial *(condicionada ao gate de diversão do M3; só entra se o playtest com amigos aprovar)*

- [ ] **M4.1 — Arte final: Magos, Rig, Expressões e Cosméticos** *(fatiado no S0.8: rig/animação por IA é o elo fraco — 1 PR por fatia, sequenciais; regra prática para `.glb` de IA em `M4.1`–`M4.5`: sempre passar por decimate/limpeza, aplicar `Scale (1,1,1)`, pivô na base `(0,0,0)` e conferir UVs do `palette_atlas` no Blender antes do commit)*
  - [x] **M4.1a — Modelo + rig 15–18 ossos + pesos** · branch: `m4/art-wizards-rig` *(antecipado p/ o M0.5 por decisão do Matheus em 23/12/2026; pendência: upload do GLB via LFS)*
    - Arquivos: `assets/models/char_wizard.glb` (IA/modelo gratuito modificado por IA; proveniência em `docs/DEPENDENCIES.md`), `BoneAttachment3D` (`HatBone`/`BeardBone`/`HandR`/`HandL`/`HeadBone`)
    - Pronto quando: personagem dentro do orçamento (`docs/CONTRACTS.md` §10), deformação sem colapso em agachar/carregar/tombo, sockets estáveis sem *drift*.
  - [ ] **M4.1b — Animações base** · branch: `m4/art-wizards-anim` *(base procedural entregue no M0.5; aqui ficam refinamento, tombo/fala expressivos e transições sem pops)*
    - Arquivos: animações de locomoção/salto/agachar/carregar/tombo (geradas/retargetadas por IA)
    - Pronto quando: tombo e fala (RMS) expressivos em clipe; transições sem pops visíveis a 1080p.
  - [ ] **M4.1c — Expressões + cosméticos** · branch: `m4/art-wizards-cosmetics`
    - Arquivos: expressões (piscar, boca "O" em tombo/queda, esforço em item pesado), 5 chapéus e 3 barbas do GDD §6.3, 4 cores de poncho
    - Pronto quando: 4 cores legíveis (mais silhueta de chapéu para daltonismo), chapéu/barba desprendem e reencaixam sem *drift*.
- [ ] **M4.2 — Arte final: Vassoura (4 modelos), Guincho, Grimório, Contrato e Altares** · branch: `m4/art-hero-props`
  - Arquivos: `assets/models/veh_broom_*.glb` (4 tiers), `prop_winch.glb`, `prop_grimoire.glb`, `prop_contract.glb`, `prop_altar.glb`
    - Produção por IA/modelos gratuitos modificados por IA (proveniência em `docs/DEPENDENCIES.md`).
  - Pronto quando: hero assets dentro do orçamento (`docs/CONTRACTS.md` §10), cesto reage à carga assimétrica, Grimório/Contrato legíveis sobre o ombro em 1080p, altar apaga visualmente após uso.
- [ ] **M4.3 — Arte final: Inimigos, Armadilhas, Puzzles e Loot** · branch: `m4/art-enemies-loot`
  - Arquivos: `enemy_pigeon.glb`, `enemy_inspector.glb`, `enemy_mannequin.glb`, shader da Sombra de Fenda, 3 armadilhas, 2 puzzles, 6 itens de uso duplo + piscina de sucata
    - Produção por IA/modelos gratuitos modificados por IA (proveniência em `docs/DEPENDENCIES.md`; nenhum inimigo pode imitar IP de terceiros).
  - Pronto quando: silhuetas reconhecíveis a 25 m (teste de silhueta preta), Manequim com poses congeladas inquietantes, todos os props ≤5k tris mantendo colisores e layers existentes.
- [ ] **M4.4 — Arte final: Ilha-Base + Módulos 1–5** · branch: `m4/art-world-batch-1`
  - Arquivos: `hub_island.tscn` + estacionamento, entrada e 3 corredores com `.glb` finais, `triplanar_noise.tres`, post-its do Barnabé, Rádio Fenda FM e cartazes diegéticos
    - Produção por IA/modelos gratuitos modificados por IA (proveniência em `docs/DEPENDENCIES.md`).
  - Pronto quando: zero greybox visível nos módulos 1–5 e Ilha-Base; ≤60k tris e ≤2 luzes dinâmicas com sombra/módulo; `module_connectors` e testes BFS 100% preservados.
- [ ] **M4.5 — Arte final: Módulos 6–10 + Travessia Aérea** · branch: `m4/art-world-batch-2`
  - Arquivos: câmara fria, estoque, caixas, escritório/cofre, doca + anéis de vento, destroços giratórios e baús em balão
    - Produção por IA/modelos gratuitos modificados por IA (proveniência em `docs/DEPENDENCIES.md`).
  - Pronto quando: contraste claro entre corredor iluminado e Câmara Fria (`cold_storage_env.tres`, 30% terror); 100 seeds BFS seguem verdes; zero vazamento de luz/fog.
- [ ] **M4.6 — VFX Finais, Juice, UI Diegética e Acessibilidade** · branch: `m4/vfx-juice-ui`
  - Arquivos: polimento de efeitos das 4 magias, popup diegético de dano de loot (>4 m/s), carimbos do Contrato, roda de pings/emotes, menu principal/lobby/pausa e painel de acessibilidade
  - Pronto quando: zero menu em tela cheia durante a ação; toggle de *camera shake*, tamanho de legendas e clareza das cores de jogador testados com mouse e gamepad; **revisão de coerência visual**: todos os assets gerados por IA em sessões diferentes conferidos contra o palette atlas e o Golden Corner (M2.7e) como âncora — paleta, proporções, chanfro e roughness consistentes, sem asset destoando do conjunto.
- [ ] **M4.7 — Passe Final de Áudio Espacial 3D, Reverb por Módulo e Legendas** · branch: `m4/audio-spatial`
  - Arquivos: mix final em `autoload/audio_manager.gd`, zonas de reverb (`Area3D` corredor vs. câmara fria), catálogo completo de SFX/ambiências OGG (`−16 LUFS`) e legendas de eventos sonoros
  - Pronto quando: todo evento crítico (tombo, buzina, Fiscal, passo do Manequim, Sombra, quebra de item) tem SFX espacial + legenda acessível; zero *clipping* com 4 jogadores + VoIP.
- [ ] **M4.8 — Otimização, Shader Baker (Godot 4.7.2), Presets Gráficos e Profiling** · branch: `m4/optimization`
  - Arquivos: Shader Baker configurado, presets baixo/médio/alto salvos em `user://settings.cfg`, LOD/occlusion culling e relatório de profiling no PR
  - Pronto quando: ≥60 fps (`≤16,6 ms`) em 1080p Preset Médio na GPU alvo (GTX 1060), ≤700 draw calls/vista, ≤1,5 GB VRAM, zero *shader stutter* visível na 1ª partida; preset baixo desliga SSAO e fog volumétrica.
- [ ] **M4.9 — Export Presets, Build Reproduzível e QA Pré-Demo** · branch: `m4/export-demo`
  - Arquivos: `export_presets.cfg` (Windows D3D12 + Linux Vulkan, `docs/CONTRACTS.md` §11), script de build limpo, revisão PT-BR+EN e checklist de QA
  - Pronto quando: build reproduzível de clone novo nas duas plataformas, 0 crashes críticos, reconexão/save corrompido/gamepad validados, versão e tamanho registrados no PR.
- [ ] **M4.10 — Página Steam, Kit de Clipes e Playtest Fechado (50 grupos)** · branch: `chore/steam-page` *(decisão humana: app id e marca — busca USPTO/INPI antes da página; preço US$ 7,99 / R$ 24,99, sem 4-pack, bundles cruzados)*
  - Arquivos/entregas: cápsula gerada por IA (com divulgação de IA no formulário/página do Steam), 5+ screenshots in-game reais, trailer/clipes 15–30s, aviso co-op 2–4, PT-BR+EN
  - Pronto quando: página no ar (momento decidido após o gate de diversão, sem compromisso de data), demo distribuível para 50 grupos externos via Steam P2P sem crash crítico; calendário de referência **condicional** ao gate de diversão: **Witch Fest 22–26/04/2027 → Next Fest 14–21/06/2027 (inscrição até 25/04/2027)** — só vira compromisso se o gate aprovar a tempo; métricas de wishlist/clipe avaliadas antes de Early Access. Placar Steam da Expedição Diária só se sobrar tempo aqui/pós-demo.
- [ ] **GATE M4 (Playtest externo — Go/No-Go):** 50 grupos jogam remotamente sem crash crítico e com ≥60 fps em PC médio.
