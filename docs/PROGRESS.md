# PROGRESSO E BACKLOG DE MÓDULOS — BROOMMATES

Rastreador oficial de implementação módulo a módulo (**1 módulo = 1 branch = 1 PR**).  
Referências obrigatórias: [`docs/GDD.md`](GDD.md) (v3.1) · [`docs/CONTRACTS.md`](CONTRACTS.md) · [`AGENTS.md`](../AGENTS.md).

> **Instrução para agentes de IA:** Antes de iniciar uma tarefa, verifique qual é o próximo item `[ ]` na sequência do marco atual. Trabalhe apenas naquele módulo, use o nome de branch sugerido, atualize `docs/CONTRACTS.md` se criar contratos novos e marque o item como `[x]` no próprio PR.

---

## Setup Inicial

- [x] **S0.1 — Estrutura do repositório, GDD v3.1, AGENTS.md e higiene Git/LFS** (`chore/repo-setup`, PR #1)
- [x] **S0.2 — CI headless Godot 4.3, `docs/CONTRACTS.md` e `docs/PROGRESS.md`** (`chore/ai-workflow-ci`)

---

## M0 — Vassoura divertida? *(offline, greybox)*

- [ ] **M0.1 — `WorldEnvironment` e materiais base toy** · branch: `m0/world-environment`
  - Arquivos: `assets/environments/base_world_env.tres`, `assets/materials/toy_matte_base.tres`, `scenes/main/game_world.tscn` (piso greybox + luz `#FFF1D6` + AgX + SSAO + preset baixo sem SSAO/fog volumétrica)
  - Pronto quando: cena abre limpa no Godot 4.3 com leitura visual toy quente e CI verde.
- [ ] **M0.2 — Mago em 3ª pessoa (`wizard_player`) + tombo + acessórios soltos** · branch: `m0/wizard-player`
  - Arquivos: `scenes/player/wizard_player.tscn`, `scenes/player/detached_prop.tscn`, scripts modulares (<250 linhas)
  - Pronto quando: locomoção `CharacterBody3D`, câmera 3ª pessoa (sem FPS), agarrar/arremessar básico e tombo animado (1,2–2,0s) soltando chapéu e barba como `RigidBody3D`.
- [ ] **M0.3 — Vassoura compartilhada (`broom`) com 2 controles locais** · branch: `m0/broom-controller`
  - Arquivos: `scenes/vehicles/broom.tscn`, `data/brooms/apprentice_broom.tres`, `data/brooms/broom_data.gd`
  - Pronto quando: `RigidBody3D` com auto-estabilização, 2 conjuntos de teclas locais (`p1_*` e `p2_*`), efeito de peso da carga e âncora automática ao pousar.
- [ ] **M0.4 — Arena de greybox M0 integrada** · branch: `m0/greybox-playground`
  - Arquivos: integração em `scenes/main/game_world.tscn` com obstáculos, anéis de teste e abismo com retorno seguro
  - Pronto quando: 2 jogadores locais conseguem embarcar, pilotar, derrubar chapéu e pousar sem erros no console.
- [ ] **GATE M0 (Playtest humano — Go/No-Go):** 2 pessoas pilotam por 5 min sem tutorial longo e riem. Se frustrar ou exigir >60s de explicação, pivotar controle antes do M1.

---

## M1 — Rede + voz

- [ ] **M1.1 — `NetworkManager` (ENet LAN + lobby host/join)** · branch: `m1/network-manager`
- [ ] **M1.2 — Sincronização de 4 magos + `player_input.gd`** · branch: `m1/player-sync`
- [ ] **M1.3 — Vassoura host-autoridade + assentos dinâmicos (2–4)** · branch: `m1/broom-network`
- [ ] **M1.4 — Guincho de corda falsa (`winch.tscn`, linha visual + mola)** · branch: `m1/winch-spring`
- [ ] **M1.5 — Spike de VoIP por proximidade (`proximity_voice.gd`) + camada Steam P2P/relay** · branch: `m1/voice-and-steam`
- [ ] **GATE M1 (Playtest humano — Go/No-Go):** 4 instâncias em redes diferentes voam sem jitter grave e se ouvem por proximidade (ou decide-se cortar mecânicas de voz).

---

## M2 — Loop completo

- [ ] **M2.1 — `GameManager`, `EconomyManager` e `tests/run_tests.gd`** · branch: `m2/core-managers`
- [ ] **M2.2 — Ilha-Base (`hub_island.tscn`) e 1 ilha fixa manual** · branch: `m2/hub-and-first-island`
- [ ] **M2.3 — Grimório, Contrato diegético e Altar de transcrição** · branch: `m2/grimoire-contract`
- [ ] **M2.4 — 3 magias (Empurrão, Swap, Levitação) + `SpellData`** · branch: `m2/spells-core`
- [ ] **M2.5 — Itens frágeis, sucata comum (15–45), cota de 3 noites e página arrancada** · branch: `m2/loot-and-economy`
- [ ] **GATE M2 (Playtest humano — Go/No-Go):** Grupo sai, voa, grava magia, volta, vende, guarda página, compra upgrade e entra no Ciclo 2 sem ajuda do dev.

---

## M3 — Variedade e economia

- [ ] **M3.1 — Gerador determinístico por seed + BFS + 10 módulos do supermercado** · branch: `m3/island-generator`
- [ ] **M3.2 — Modificadores de rota (`RouteModifierData`) e 4ª magia (Ímã Caótico)** · branch: `m3/modifiers-and-magnet`
- [ ] **M3.3 — `NoiseSystem` + `BaseEnemy` + Pombo + Fiscal + Manequim (LOS da cabeça) + Sombra de Fenda** · branch: `m3/enemies-and-noise`
- [ ] **M3.4 — 3 armadilhas (Ventilador, Mina de Mola, Esteira)** · branch: `m3/traps`
- [ ] **M3.5 — Customização chapéu/barba + telemetria e recalibração de cota** · branch: `m3/cosmetics-and-balance`
- [ ] **GATE M3 (Playtest humano — Go/No-Go):** Mesma seed = mesma ilha em todos; sessão de 30 min gera comédia orgânica e 1 susto; Ciclo 1 pago por 65–75% dos grupos.

---

## M4 — Demo pública

- [ ] **M4.1 — Passe de arte final Stylized Toy PBR + áudio espacial 3D + `AudioManager`** · branch: `m4/art-and-audio`
- [ ] **M4.2 — Otimização (60 fps em GTX 1060 1080p), preset gráfico baixo e build de demo** · branch: `m4/polish-and-demo`
- [ ] **GATE M4 (Playtest externo — Go/No-Go):** 50 grupos jogam remotamente sem crash crítico e com 60 fps em PC médio.
