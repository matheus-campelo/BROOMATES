# PROGRESSO E BACKLOG DE MÓDULOS — BROOMMATES

Rastreador oficial de implementação módulo a módulo (**1 módulo = 1 branch = 1 PR**).
Referências obrigatórias: [`docs/GDD.md`](GDD.md) (v3.2) · [`docs/CONTRACTS.md`](CONTRACTS.md) · [`docs/DEPENDENCIES.md`](DEPENDENCIES.md) · [`AGENTS.md`](../AGENTS.md).

> **Instrução para agentes de IA:** Antes de iniciar uma tarefa, verifique qual é o próximo item `[ ]` na sequência do marco atual. Trabalhe apenas naquele módulo, use o nome de branch sugerido, declare a árvore de nós antes de codar, atualize `docs/CONTRACTS.md` se criar contratos novos e marque o item como `[x]` no próprio PR. Não pule itens nem junte dois itens no mesmo PR: se um item parecer grande demais, proponha o fatiamento neste arquivo num PR `chore/` antes de implementar.
>
> **Definition of Done (todo item):** CI verde · nenhum erro/warning novo no console do Godot 4.7.2-stable · contratos novos registrados em `docs/CONTRACTS.md` · item marcado `[x]` · PR descreve como testar manualmente em ≤5 passos.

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

---

## M0 — Vassoura divertida? *(offline, greybox)*

- [x] **M0.1 — `WorldEnvironment` e materiais base toy** · branch: `m0/world-environment`
  - Arquivos: `assets/environments/base_world_env.tres`, `assets/environments/base_world_env_low.tres` (preset baixo), `assets/materials/toy_matte_base.tres`, `scenes/main/graphics_preset.gd` (troca de preset, `-- --preset=low`), expansão de `scenes/main/game_world.tscn` (piso greybox + luz `#FFF1D6` + AgX + SSAO + preset baixo sem SSAO/fog volumétrica)
  - Pronto quando: cena abre limpa no Godot 4.7.2-stable com leitura visual toy quente e CI verde.
- [x] **M0.2 — Mago em 3ª pessoa (`wizard_player`) + tombo + acessórios soltos** · branch: `m0/wizard-player`
  - Arquivos: `scenes/player/wizard_player.tscn`, `scenes/player/wizard_player.gd`, `scenes/player/third_person_camera.gd`, `scenes/player/player_hands.gd`, `scenes/player/player_hud.gd`, `scenes/player/detached_prop.tscn`, `scenes/player/detached_prop.gd`, `scenes/main/tumble_test_pad.gd`, `tests/run_tests.gd`, integração em `scenes/main/game_world.tscn` (com `.gd.uid` versionados)
  - Pronto quando: locomoção `CharacterBody3D`, câmera 3ª pessoa (sem FPS), agarrar/arremessar básico e tombo animado (1,2–2,0s) soltando chapéu e barba como `RigidBody3D`. Input só pelas ações canônicas de `docs/CONTRACTS.md` §2 (teclado/mouse e gamepad).
- [ ] **M0.3 — Vassoura compartilhada (`broom`) com 2 controles locais** · branch: `m0/broom-controller`
  - Arquivos: `scenes/vehicles/broom.tscn`, `data/brooms/apprentice_broom.tres`, `data/brooms/broom_data.gd`
  - Pronto quando: `RigidBody3D` com auto-estabilização, ações locais `p1_*`/`p2_*` já codificadas no `project.godot` (teclado dividido ou 2 gamepads), efeito de peso da carga e âncora automática ao pousar.
- [ ] **M0.4 — Arena de greybox M0 integrada** · branch: `m0/greybox-playground`
  - Arquivos: integração em `scenes/main/game_world.tscn` com obstáculos, anéis de teste e abismo com retorno seguro
  - Pronto quando: 2 jogadores locais conseguem embarcar, pilotar, derrubar chapéu e pousar sem erros no console.
- [ ] **GATE M0 (Playtest humano — Go/No-Go):** 2 pessoas pilotam por 5 min sem tutorial longo e riem. Se frustrar ou exigir >60s de explicação, pivotar controle antes do M1.

---

## M1 — Rede + voz

- [ ] **M1.1 — `NetworkManager` (ENet LAN + lobby host/join)** · branch: `m1/network-manager`
  - Arquivos: `autoload/network_manager.gd`, `scenes/main/main_menu.tscn`, `scenes/main/lobby.tscn`
  - Pronto quando: menu principal leva ao lobby; host cria sala, cliente entra por IP na LAN, sinais canônicos de `docs/CONTRACTS.md` §5 disparam, e desconexão do cliente não derruba o host. Transporte atrás de interface (ENet hoje, Steam no M1.6) conforme §7.
- [ ] **M1.2 — Sincronização de 4 magos + `player_input.gd`** · branch: `m1/player-sync`
  - Arquivos: `scenes/player/player_input.gd`, replicação em `scenes/player/wizard_player.tscn` (`MultiplayerSpawner`/`MultiplayerSynchronizer`)
  - Pronto quando: 4 instâncias veem os 4 magos se movendo com predição local só do próprio personagem; input de cliente nunca move corpo alheio (autoridade §7).
- [ ] **M1.3 — Vassoura host-autoridade + assentos dinâmicos (2–4)** · branch: `m1/broom-network`
  - Arquivos: replicação em `scenes/vehicles/broom.tscn`, tabela de assentos do GDD §3.2 como dados
  - Pronto quando: grupo de 2, 3 e 4 embarca com a divisão de eixos/verbos da tabela; passageiros travados no assento; clientes interpolam a vassoura sem jitter grave em LAN.
- [ ] **M1.4 — Guincho de corda falsa (`winch.tscn`, linha visual + mola) + objeto compartilhado + Modo Guindaste/Buzina Arcana** · branch: `m1/winch-spring`
  - Arquivos: `scenes/vehicles/winch.tscn`, `scenes/vehicles/winch.gd`, `scenes/objects/shared_crate.tscn` (caixa física rebocável/carregável — o "1 objeto compartilhado" do gate M1 no GDD §9; o `loot_item` completo vem no M2.6)
  - Pronto quando: operador dispara, engata alvo da layer `winch_target`, reboca com força de mola simulada no host; a caixa compartilhada é vista igual por todos os clientes (host-autoridade, interpolação); nenhuma cadeia física segmentada. **Modo Guindaste** (hover estabilizado sobre claraboias + içamento pelo teto) e **Buzina Arcana** entram aqui, junto do guincho — nunca no M0 (gate do M0 intocado).
- [ ] **M1.5 — Spike de VoIP por proximidade** · branch: `m1/voice-spike`
  - Arquivos: `scenes/voice/proximity_voice.gd`, decisão registrada em `docs/DEPENDENCIES.md`
  - Pronto quando: relatório curto no PR com latência/qualidade medidas em 2 redes diferentes. **VoIP espacial é inegociável (GDD v3.2 §0.2):** se a implementação reprovar, troca-se a implementação (contingência TwoVoip Opus+RNNoise sobre SteamMultiplayerPeer) — sem plano B Discord. Inclui **barba/chapéu vibrando com o RMS do microfone** (GDD §3.6).
- [ ] **M1.6 — Camada Steam P2P/relay** · branch: `m1/steam-p2p`
  - Arquivos: addon vendorizado conforme `docs/CONTRACTS.md` §9, transporte Steam atrás da interface do M1.1
  - Pronto quando: 4 instâncias em redes diferentes (NAT real) conectam via Steam relay sem abrir porta; ENet continua funcionando para dev LAN. **Obrigatório antes de qualquer playtest externo.**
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

---

## M4 — Demo pública

- [ ] **M4.1 — Passe de arte toy: módulos e Ilha-Base** · branch: `m4/art-world`
  - Arquivos: modelos GLB em `assets/models/`, materiais em `assets/materials/` (pipeline §10)
  - Pronto quando: greybox substituído nos 10 módulos + Ilha-Base mantendo silhueta legível e 60 fps no preset médio.
- [ ] **M4.2 — Passe de arte toy: magos, vassoura e props** · branch: `m4/art-characters`
  - Arquivos: modelos/animações em `assets/models/`, cosméticos chapéu/barba
  - Pronto quando: mago, vassoura, Grimório, Contrato e loot no padrão Stylized Toy PBR; tombo e acessórios soltos legíveis à distância.
- [ ] **M4.3 — Áudio espacial 3D + `AudioManager`** · branch: `m4/audio`
  - Arquivos: `autoload/audio_manager.gd`, SFX/ambiências em `assets/audio/`
  - Pronto quando: SFX posicionais dos eventos do GDD (tombo, buzina, transcrição, Fiscal), ambiência por módulo e legendas de sons importantes.
- [ ] **M4.4 — Otimização e presets gráficos** · branch: `m4/optimization`
  - Arquivos: presets baixo/médio/alto, perfil de performance registrado no PR
  - Pronto quando: 60 fps em GTX 1060 1080p no preset médio; preset baixo desliga SSAO e fog volumétrica.
- [ ] **M4.5 — Export presets e build de demo** · branch: `m4/export-demo`
  - Arquivos: `export_presets.cfg` (Windows + Linux, §11), script de build reproduzível
  - Pronto quando: build limpa a partir de clone novo, roda fora do editor nas duas plataformas e o PR registra tamanho/versão.
- [ ] **M4.6 — Página Steam e playtest fechado** · branch: `chore/steam-page` *(decisão humana: app id e marca — busca USPTO/INPI antes da página; preço US$ 7,99 / R$ 24,99, sem 4-pack, bundles cruzados)*
  - Pronto quando: página no ar cedo (PT-BR+EN, aviso co-op 2–4, zero arte de IA na cápsula), demo distribuível para 50 grupos externos via Steam P2P, sem crash crítico; calendário Witch Fest 22–26/04/2027 → Next Fest 14–21/06/2027 (inscrição até 25/04/2027); métricas de wishlist/clipe avaliadas antes de Early Access. Placar Steam da Expedição Diária só se sobrar tempo aqui/pós-demo.
- [ ] **GATE M4 (Playtest externo — Go/No-Go):** 50 grupos jogam remotamente sem crash crítico e com 60 fps em PC médio.
