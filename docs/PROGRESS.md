# PROGRESSO E BACKLOG DE MÓDULOS — BROOMMATES

Rastreador oficial de implementação módulo a módulo (**1 módulo = 1 branch = 1 PR**).
Referências obrigatórias: [`docs/GDD.md`](GDD.md) (v3.2) · [`docs/CONTRACTS.md`](CONTRACTS.md) · [`docs/ART_DIRECTION.md`](ART_DIRECTION.md) · [`docs/DEPENDENCIES.md`](DEPENDENCIES.md) · [`AGENTS.md`](../AGENTS.md).

> **Instrução para agentes de IA:** Antes de iniciar uma tarefa, verifique qual é o próximo item `[ ]` na sequência do marco atual. Trabalhe apenas naquele módulo, use o nome de branch sugerido, declare a árvore de nós antes de codar, atualize `docs/CONTRACTS.md` se criar contratos novos e marque o item como `[x]` no próprio PR. Não pule itens nem junte dois itens no mesmo PR: se um item parecer grande demais, proponha o fatiamento neste arquivo num PR `chore/` antes de implementar.
>
> **Definition of Done (todo item):** CI verde · nenhum erro/warning novo no console do Godot 4.7.2-stable · contratos novos registrados em `docs/CONTRACTS.md` · item marcado `[x]` · PR descreve como testar manualmente em ≤5 passos.

> **Objetivo e ordem (decisão do Matheus, 22/12/2026):** a ideia é ter um **jogo pronto para testar com os amigos**; se for divertido, ajustamos para tornar comercial. Marco principal = fim do **M3** (jogo jogável completo) + **gate de diversão** no playtest com amigos. O **M4 inteiro é fase comercial condicionada** a esse gate — só entra se o playtest aprovar a diversão. Página Steam, cápsula e calendário Witch Fest → Next Fest **não são compromisso de data**: são decisão posterior ao gate (datas mantidas como referência condicional).
>
> **Cronograma reestimado (Onda 1 Nota 10, 23/12/2026):** **M1 = 4–7 semanas** (spike Steam/VoIP cedo no M1.0, app id depois do teste com amigos, build distribuível com dono no M1.8). Total honesto até o gate de diversão: M0 (~1) + M1 (4–7) + M2 (3–4) + M3 (3–5) = **11–17 semanas**, M4 à parte. A estimativa "9–14 semanas até demo pública" do GDD §9 está superada operacionalmente (ela nem incluía o M4 na soma) até o GDD ser atualizado por decisão registrada; nenhum agente promete data a partir do número antigo.
>
> **Verdade deste arquivo:** `[x]` = **mergeado na main com CI verde no remoto** (receita em `docs/CONTRACTS.md` §13). Item pronto só numa cópia local/integrada fica `[ ]` com anotação "(local, PR #N aberto)". Em 24/12/2026: M0.3/M0.4/M0.5 estão mergeados e o GLB do mago está na main (PR #20); a main tem CI verde desde o PR #21.

## Estado dos testes e do CI (Onda 2 — limpeza, 23/12/2026)

O CI (`.github/workflows/ci.yml`, Godot 4.7.2-stable headless) roda nesta ordem: GLB do mago real (reprova se for ponteiro LFS/ausente) → import sem `ERROR:`/`SCRIPT ERROR:` → `--check-only` em **todo** `.gd` do projeto, com o teto de **250 linhas efetivas/script como erro** (ponto-e-vírgula fora de string/comentário conta como linha escondida — comprimir não cumpre o teto; não há exceção) → `tests/run_tests.gd` → checks de animação/controles/carry (`anim_arm`, `anim_breath`, `anim_secondary`, `anim_correcoes`, `controls_camera`, `carry_anchor`) → checks de broom feel/P2/objetivo/cesto/áudio/VFX/perf/juice, salas em rede (`tests/network_manager_check.gd`), menu com lobby (`tests/menu_lobby_check.gd`), magos em rede, com quatro processos do jogo (`tests/player_sync_check.gd`), e vassoura em rede: regras (`tests/broom_rules_check.gd`), estados de input (`tests/input_states_check.gd`) e voo com dois a quatro jogos (`tests/broom_sync_check.gd`, `tests/broom_crew_check.gd`) → loop E2E do M0 (`tests/m0_loop_simulation.gd`). Cada suíte só passa com exit 0 **e** marcador de resumo verde no log **e** zero `SCRIPT ERROR:`/`FAIL:`; não há retry (retry esconderia flake real).

- **Split dos arquivos acima do teto:** `tests/anim_correcoes_check.gd` tinha 300 linhas; a parte carry/rig virou `tests/anim_correcoes_rig_tests.gd` (`AnimCorrecoesRigTests`, chamada pelo check principal) — 227 + 120 linhas, mesmos 48 asserts verdes. O runner `tests/run_tests.gd` também foi quebrado ao passar do teto (contratos de UI do HUD/anel em `tests/scene_ui_contract_tests.gd`). No PR #21 saíram os quatro últimos acima do teto: áudio em `scenes/audio/audio_binder.gd`, `audio_locomotion_poller.gd` e `audio_turbo_loop.gd`, braços em `scenes/player/wizard_arm_solver.gd`, limiares de impacto em `tests/comic_thresholds_check.gd` e fase de voo do juice em `tests/juice_flight_phase.gd`. O teto é erro no CI: quem crescer um arquivo além de 250 linhas efetivas quebra o próprio PR até quebrar o arquivo de verdade.
- **Áudio/VFX/perf promovidos ao CI (Onda 2):** `scenes/audio/audio_sfx_check.gd` (receitas com seed fixa, pico/RMS, binds por sinal), `scenes/vfx/vfx_headless_check.gd` (efeitos, orçamento de partículas, `CameraJuice`, diretor por sinais) e `tests/perf_check.gd`. O perf só **trava orçamento estático** (tris/mago ≤20k, superfícies-vista como proxy de draw calls ≤700, luzes com sombra ≤2); tempo de frame é impresso para comparação, **nunca assertado** — runner compartilhado não mede CPU/GPU de forma estável, e fps/VRAM/draw calls reais seguem N/D headless (o gate de performance continua exigindo máquina real, M4.8).
- **Temporário removido:** `tests/tmp_carry_director.gd` foi apagado — era duplicata sem asserts do diretor de demo `tools/demo/carry_fix_demo_director.gd`. Diretores em `tools/demo/` são roteiros de vídeo com `quit(0)` incondicional: **não são testes** e nunca contam como prova de regressão.
- Check novo de qualquer frente só entra no CI com marcador de resumo verde obrigatório e sem depender de tempo de parede/GPU; assert de performance em runner compartilhado é proibido pelo mesmo motivo do perf acima.

## Gates mensuráveis (fonte única de limiares)

Regras gerais: gate se mede com gente de fora do desenvolvimento, sessão gravada/registrada (tempo, intervenções do dev, crashes, métricas do GDD §9: tempo até a 1ª risada, quedas/noite, conclusão da raid, sucesso na cota, duração, "jogaria de novo amanhã?" sim/não). **Ajuda do dev** = qualquer instrução fora das placas/UI do jogo; contou, registra. Reprovar um gate não é "seguir mesmo assim": vale a ação de no-go da tabela, com timebox de iteração registrado antes de repetir o gate. Percentual sem amostra mínima declarada não aprova nada — reportar a contagem crua.

| Gate | Amostra mínima | Limiares de aprovação (todos) | No-go (o que acontece se reprovar) |
| --- | --- | --- | --- |
| **M0** | 2 duplas novas (4 pessoas, nenhum dev jogando) | Explicação ≤60s cronometrada por dupla; cada dupla embarca, passa ≥2 dos 3 anéis e pousa/ancora em ≤5 min; 0 intervenções; 1ª risada ≤3 min em ≥1 dupla; frustração autorrelatada ≤2/5 nas duas duplas | Pivotar esquema de controle (ex.: 1 piloto + operadores) e repetir o gate; M1 não começa |
| **M1** | 4 instâncias, ≥2 redes/NAT reais distintos (meta: 4), build do M1.8 | Sessão de 20 min de voo conjunto: 0 desconexões, 0 crashes; RTT via relay p95 ≤150 ms e perda ≤2% nas redes testadas; correção de posição da vassoura nos clientes sem salto visível >0,5 m em voo reto (registro do spike M1.0); VoIP: frases-teste inteligíveis a 2 m e 10 m, atenuadas a 25 m, latência boca-ouvido ≤300 ms, mute/PTT/volume por jogador funcionando; rejoin retoma o assento em ≤60s | Rede: iterar interpolação/autoridade antes de conteúdo M2. VoIP: trocar a implementação dentro do orçamento 4–7 sem — **nunca assumir Discord nem cortar o recurso**; se a 2ª implementação também reprovar, parar e decidir com o Matheus antes de gastar no M2 |
| **M2** | 2 grupos novos (2–4 jogadores cada) | Cada grupo completa sair → voar → transcrever → voltar → vender → guardar página → comprar upgrade → entrar no Ciclo 2 com 0 ajudas e 0 bloqueios (softlock/crash); noite completa ≤15 min por grupo na 2ª tentativa; 0 perda de save/economia entre fechar e reabrir | Corrigir o passo que exigiu ajuda (onboarding diegético/UI) e repetir com grupo novo; não empilhar M3 sobre loop que precisa de dev do lado |
| **M3** | Sessões de 30 min; economia: n ≥ 20 grupos para declarar percentual | Mesma seed = mesma ilha em todos (100 seeds headless verdes + conferência visual em 3 seeds); ≥2/3 dos grupos relatam ≥1 momento cômico não roteirizado e ≥1 susto na sessão; Ciclo 1 pago por 65–75% **somente com n ≥ 20** (com n menor: registrar "X de Y grupos" e seguir coletando, sem declarar a meta atingida); receita/noite registrada separando 2/3/4 jogadores | Recalibrar cota/economia (M3.11) e/ou cortar pela lista de corte abaixo antes de conteúdo novo; gate de diversão não roda com economia fora da faixa sem decisão registrada |
| **Diversão** (marco principal) | ≥3 grupos de amigos, sem dev na sessão | ≥2/3 dos grupos jogam ou pedem 2ª sessão em até 7 dias sem serem cobrados; "jogaria de novo amanhã?" ≥75% sim entre os jogadores; 0 bloqueios técnicos que encerrem a sessão | M4 não abre. Iterar no loop/M3 com timebox registrado (o que muda, em quanto tempo, qual métrica move) e repetir; gasto comercial (página, cápsula, festival) proibido antes de aprovar |
| **M4** | 50 grupos externos via Steam | ≥95% das sessões sem crash crítico; ≥60 fps com p95 de frame ≤16,6 ms em 1080p preset médio na GPU alvo declarada (GTX 1060 ou equivalente nomeado); wishlist/clipes medidos e registrados antes de decidir Early Access | Adiar demo/festival e corrigir estabilidade/performance; não lançar demo que reprova no próprio gate |

## Critérios nota-10 por ponto

Régua da Operação Nota 10 registrada para não depender de memória de auditoria. "10/10" aqui é limiar verificável, não elogio: cada ponto só fecha com a evidência da coluna 3 registrada no PR/gate correspondente.

| Ponto | 10/10 significa | Evidência exigida |
| --- | --- | --- |
| Divertido em 60s sem tutorial | Dupla nova entende e ri sem explicação longa | Gate M0 nos limiares acima (≤60s, 1ª risada ≤3 min) |
| Juice | Tombo, pouso, turbo, transcrição e quebra têm feedback visual+sonoro legível em clipe mudo | M2.7c/d + M2.8 no ar antes do gate de diversão; clipe de 15–30s revisado no PR do M4.6 |
| Leitura visual | Silhuetas e ameaças reconhecíveis a 25 m; 3 moods da `ART_DIRECTION.md` distinguíveis em screenshot | Teste de silhueta preta (M4.3) + 3 screenshots Golden Corner (M2.7e) aprovados |
| Controles somem | Nenhum input vaza entre estados; divisão por assento aprendida em 1 sessão | Tabela de estados `CONTRACTS.md` §2.3 com teste por transição; gate M1 sem relato de "conjurei sentado" |
| Performance/orçamentos | Orçamentos de `CONTRACTS.md` §10–§11 medidos, não presumidos, já no M1 (4 magos + vassoura em rede) | Relatório de frame/CPU no gate M1 e no M4.8; p95 ≤16,6 ms 1080p preset médio |
| Arquitetura sem reescrita | Rede/VoIP/Steam validados em spike antes de conteúdo depender deles | Spike M1.0 registrado em `DEPENDENCIES.md`; M2 não começa com decisão de transporte/VoIP aberta |
| Arte coesa | Assets de IA de sessões diferentes conferem contra palette atlas + Golden Corner a cada lote, não só no M4.6 | Checklist visual no PR de cada lote de arte (M4.1–M4.5) |
| Escopo termina | Todo sistema do GDD tem item dono (mapa abaixo); item = 1 PR; lista de corte conhecida | Mapa GDD→item sem linha "sem dono"; itens grandes fatiados antes de implementar |
| Zero dívida bloqueante | Main = verdade: merges feitos, LFS no remoto, docs sem contradição conhecida | Receita `CONTRACTS.md` §13 cumprida; grep de contradições (Discord/M4/estimativas) limpo nos docs operacionais |

## Mapa GDD → item (sistemas sem dono, mapeados na Onda 1)

Mapeamento, **não escopo novo**: cada linha é sistema já descrito no GDD que não tinha item explícito. Onde o item é novo (M1.0, M1.8, M2.9–M2.13), ele só fatia o que o GDD já pede; onde já havia item, o "pronto quando" dele foi explicitado.

| Sistema (GDD) | Dono |
| --- | --- |
| Spike Steam/VoIP cedo; decisão netfox × manual; licença GodotSteam | **M1.0** (novo) |
| App id Steam (dono Matheus, depois do teste com amigos) + build distribuível mínimo + canal p/ amigos | **M1.0** (decisão) + **M1.8** (novo) |
| Convite Steam overlay/amigos; identidade estável p/ rejoin; versão incompatível | M1.6 / M1.7 (explicitado) |
| Troca de assento em voo; verbos Escudo (3–4) e Isca (4); Buzina por grupo | M1.3 / M1.4 (explicitado) |
| VoIP produção: atenuação, corte no abismo, PTT, mute, volume por jogador, dispositivo, RMS barba/chapéu | M1.5 (explicitado) |
| Queda: chapéu-paraquedas 6s, respawn 8s, resgate 60/75/90/110, item cai −20%, ping no paraquedas; içar pelo guincho grátis | **M2.9** (novo) |
| Mãos: leve/pesado, carregamento compartilhado 2p, arremesso carregado, ajudar caído (tombo ÷2), estamina/ofegância, escalar borda | M0.2 (base) + **M2.9** (completo em rede) |
| Ilha-Base: Mapa Estelar 3 rotas, Terminal da Guilda, Balança Arcana, Espelho, mini-arena | **M2.10** (novo; hub físico é M2.3) |
| Travessia gameplay: anéis de corrente (impulso), destroços giratórios, baús em balão, rajadas telegrafadas | **M2.11** (novo; arte final M4.5) |
| Itens de uso duplo: 6 funções individuais + piscina de spawn (6–10 itens, 1–3 destaques, média ~35) | **M2.12** (novo; loot base M2.6) |
| Ping wheel/emotes + saudação arcana; legendas de sons críticos e de quem fala (base) | **M2.13** (novo; polimento M4.6/M4.7) |
| Modificadores de rota: 6 efeitos nomeados (Apagão, Bandos, Fiscal reforçado, Loot Frágil, Ventania, Câmara Fria Aberta) | M3.4 (enumerado) |
| Pombo (ninho/recuperar), Fiscal (apreensão), Manequim (cone 100°/35 m, agarre), Sombra (atrasar com luz) | M3.7 / M3.8 (explicitado) |
| Preços que faltam: valor base por magia, cosméticos, equipamentos além da vassoura | Decisão registrada no M2.1/M3.11 antes de fechar o código (não inventar no PR) |
| Receita por tamanho de grupo (hipótese "mais mãos = mais receita") | Telemetria M3.11 separando 2/3/4; até lá é hipótese declarada |
| Settings (volume/preset/sensibilidade) e textos PT-BR→EN | M4.6 / M4.9 (dono explicitado; remapeamento é pós-MVP) |
| Métricas de playtest do GDD §9 | Tabela de gates acima (instrumento de todo gate) |

**Lista de corte (se atrasar, nesta ordem — só itens já opcionais/condicionados; conteúdo travado do MVP só cai por decisão do Matheus com PR `chore/`):** 1) placar Steam da Expedição Diária; 2) M2.7d/e além do mínimo legível (não bloqueia M3); 3) Rádio Fenda FM/post-its além do texto diegético mínimo; 4) cosméticos além de 5 chapéus/3 barbas do GDD §6.3 (não existem no MVP — não criar); 5) calendário de festivais (já condicional). Cortar VoIP, Steam relay ou build para amigos **não** é opção de corte: são pré-requisito dos gates.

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
  - A linha 4.5 atingiu EOL em 10/12/2026; pin subiu de 4.5.2-stable para **4.7.2-stable** (suporte integral, Jolt padrão, D3D12 no Windows) antes de reabrir o M0.1, para os `.tres`/`.tscn` nascerem já na versão vigente. GodotSteam 4.24 confirmado com builds para 4.7.2 (Windows+Linux) e licença customizada desde a 4.20 registrada em `docs/DEPENDENCIES.md` (corrigido no M1.0: a licença é MIT).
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
  - Arquivos: `scenes/player/wizard_player.tscn`, `scenes/player/wizard_player.gd`, `scenes/player/third_person_camera.gd`, `scenes/player/player_hands.gd`, `scenes/player/player_hud.gd`, `scenes/player/detached_prop.tscn`, `scenes/player/detached_prop.gd`, `tests/tumble_test_pad.gd`, `tests/run_tests.gd`, integração em `scenes/main/game_world.tscn` (com `.gd.uid` versionados)
  - Pronto quando: locomoção `CharacterBody3D`, câmera 3ª pessoa (sem FPS), agarrar/arremessar básico e tombo animado (1,2–2,0s) soltando chapéu e barba como `RigidBody3D`. Input só pelas ações canônicas de `docs/CONTRACTS.md` §2 (teclado/mouse e gamepad).
- [x] **M0.3 — Vassoura compartilhada (`broom`) com 2 controles locais** · branch: `m0/broom-controller`
  - Arquivos: `scenes/vehicles/broom.tscn`, `scenes/vehicles/broom.gd`, `data/brooms/apprentice_broom.tres`, `data/brooms/broom_data.gd`, cena de teste `scenes/vehicles/broom_test.tscn` (+ `broom_test.gd`, sem invadir a arena do M0.4), testes `tests/broom_test_suite.gd` chamados por `tests/run_tests.gd` (com `.gd.uid` versionados). **Emenda (auditoria de escopo):** `broom.gd` e embarque/assento (`scenes/player/seat_controller.gd` + estado `SEATED` em `wizard_player.gd`/`.tscn`) entram neste PR — sem embarque o M0.4 é impossível; inclui o fix da `CapsuleShape3D` compartilhada entre instâncias do mago
  - Pronto quando: `RigidBody3D` com auto-estabilização, ações locais `p1_*`/`p2_*` já codificadas no `project.godot` (teclado dividido ou 2 gamepads), efeito de peso da carga e âncora automática ao pousar.
  - Implementado: divisão de grupo de 2 do GDD §3.2 (Assento 1/p1 = direção yaw/roll + Turbo; Assento 2/p2 = altitude com hover + freio/âncora manual em `p2_winch` no M0, guincho volta no M1.4), deriva lenta constante + turbo (sem eixo de thrust no split), embarque/desembarque com a vassoura ancorada travando no assento, auto-estabilização que autonivela sem espiral, peso = casco + tripulação + carga (carga lateral entorta, carga pesada sobe/acelera/gira menos), âncora automática ao pousar devagar e decolagem segurando altitude para cima. Contratos em `docs/CONTRACTS.md` §2.2/§4/§4.1.
- [x] **M0.4 — Arena de greybox M0 integrada** · branch: `m0/greybox-playground`
  - Arquivos: integração em `scenes/main/game_world.tscn` com obstáculos, anéis de teste e abismo com retorno seguro; `scenes/main/greybox_arena.gd` (spawns P1/P2, pad de pouso/`BroomSpawnPoint` para o M0.3, retorno do abismo e rede fora dos limites); testes em `tests/greybox_arena_tests.gd` chamados por `tests/run_tests.gd`; contrato em `docs/CONTRACTS.md` §12. `ReferenceBarrel`/`ReferenceBall` agora usam `CylinderShape3D`/`SphereShape3D` (lembrete do M0.1 cumprido).
  - Pronto quando: 2 jogadores locais conseguem embarcar, pilotar, derrubar chapéu e pousar sem erros no console. A arena está pronta para isso (spawns, pad, anéis, obstáculos, abismo com retorno); embarcar/pilotar/pousar só fecha com a vassoura do M0.3 integrada — revalidado na cópia integrada do M0 (vassoura instanciada no `BroomSpawnPoint`, embarque da tripulação P1+P2, voo por anel, pouso/âncora e retorno do abismo em simulação headless); GATE M0 humano segue pendente. **Lacuna explícita (não fingir):** o 2º mago (`WizardPlayerP2`, `accepts_local_input=false`) está presente no spawn com física/tombo/retorno, mas **não tem input a pé nem câmera próprios** — o desenho do gate é 2 pessoas dividindo os eixos `p1_*`/`p2_*` da vassoura numa tela só (câmera do P1); input a pé do P2/câmera dividida exigiriam arquitetura nova fora do M0.4 (o `player_input.gd` em rede é o M1.2). Placas diegéticas na arena explicam decolagem/anéis/abismo/tombo para o gate de ≤60s.
- [x] **M0.5 — Mago game-ready + animações procedurais (antecipação do M4.1a + base do M4.1b)** · branch: `m0/wizard-model-animations`
  - Decisão do Matheus (23/12/2026): substituir o greybox do mago já no M0, sem esperar o M4. Arquivos: `assets/models/char_wizard.glb` (+ `.import`), `scenes/player/wizard_visual.gd`, `scenes/player/wizard_animator.gd`, `scenes/player/wizard_animations.gd`, `scenes/player/wizard_palette.gd`, integração em `wizard_player.tscn/.gd` e `detached_prop.gd`, testes em `tests/run_tests.gd`.
  - Modelo: 17.870 tris, 12 meshes nomeadas, atlas 1024² embutido, 2 materiais, rig de 18 ossos + sockets `HatBone`/`BeardBone`/`HandR`/`HandL`/`HeadBone`, 2,02 m com chapéu (cabeça ~1,47 m), pivô na base, frente `-Z`, **zero animações embutidas**. Cápsula r=0,35 h=1,6 do M0.2 mantida (chapéu vaza acima, colisão ignora chapéu; braços ±0,71 m e barba z=-0,42 podem atravessar parede visualmente — aceito no M0). `HeadAnchor` y=1,19, `NameLabel` y=2,22. Bug latente corrigido: cápsula duplicada por instância (agachar não vaza p/ o 2º mago do M0.4).
  - Animações procedurais em código (keyframes de ossos gerados em `WizardAnimations`, `AnimationPlayer` com blending 0,18 s e `RESET`): `idle`, `walk`, `run`, `crouch_idle`, `crouch_walk`, `jump`, `fall`, `carry_light_idle/walk`, `carry_heavy_idle/walk`, `tumble` (escalado p/ 1,2–2,0 s, junto do tween do VisualRoot) e `pickup` (recolher/agarrar). Chapéu/barba do tombo são as peças reais do modelo (mesh escondida + `DetachedProp` com cópia não-skinned, esfera r=0,38/0,26 por slot). Variantes P1–P4 por remapeamento de matiz do atlas em runtime (`color_variant` 0–3), sem binário novo.
  - **Passe de vida na animação (23/12/2026, feedback do Matheus: movimento travado, estrela parada, braço esticado):** camada aditiva de 3 `SkeletonModifier3D` (respiração/sway/troca de peso/cabeça vagando; springs com lag/overshoot em chapéu+estrela e barba + lag do manto; cotovelo vivo/follow-through/tremor no pesado) via `WizardLifeRig`, tuning em `data/animation/wizard_life.tres`; transições com blends por par, novas `land`/`land_hard` (absorção de pouso) e `sit_idle` (sentado vivo na vassoura). Suíte 160/160 na cópia integrada; vídeo `BROOMMATES_animacao_vida.mp4`.
  - **Binário na main:** o GLB e o PNG do atlas entraram pelo PR #20 como arquivos comuns, sem LFS, por decisão do Matheus (exceção nomeada no `.gitattributes`, ver `docs/CONTRACTS.md` §10). O CI **reprova** se o modelo estiver ausente — o fallback greybox do `WizardVisual` não mascara a suíte.
- [x] **M0.6 — Clone limpo da main roda e CI verde** · branch: `m0/fix-clean-clone`
  - Arquivos: `.gitattributes` (os dois binários do mago deixam de aparecer como modificados num clone novo), placas da arena e instância do P2 marcada como editável em `scenes/main/game_world.tscn` (sem a marca, a build exportada mostrava a câmera do P2 e perdia o nome dele), pilha de voo do HUD em `scenes/player/hud_flight_widgets.gd`, `tests/scene_ui_contract_tests.gd` (texto de cada placa cabe na tábua; a cena exportada mantém a câmera do P2 desligada e o nome dele) e `scenes/player/wizard_visual.gd` (o mago original também aparece numa build exportada). Os splits acima do teto e o loop E2E determinístico entraram antes, pelo PR #21.
  - Pronto quando: clone novo importa sem erro e sem arquivo modificado, as 17 suítes do CI passam, e no jogo renderizado duas pessoas andam, embarcam, passam pelos 3 anéis e pousam.
- [x] **M0.7 — Placa do abismo, faixa final e câmera fora do chapéu** · branch: `inf/corrigir-placa-do-abismo-faixa-final-e-camera-na-61cf`
  - Arquivos: `scenes/main/game_world.tscn` (a placa do abismo sai de dentro da rampa e fica ao lado da borda, virada para o pad), `scenes/player/player_hud.gd` (a faixa do objetivo desce para baixo do título quando a janela é estreita demais para os dois), `scenes/player/camera_boom.gd` + `third_person_camera.gd` (com parede atrás, a câmera sobe por cima do chapéu em vez de parar no ombro; em voo, a viga do arco não a puxa mais para dentro do mago), `tests/camera_boom_tests.gd` e `tests/scene_ui_contract_tests.gd`.
  - Pronto quando: o texto da placa do abismo é lido inteiro de frente, a pontuação final não cobre BROOMMATES a 1280 px de largura, e a câmera fica fora do chapéu com o mago encostado na parede e com a vassoura passando sob o arco.
- [x] **M0.8 — Placa dos anéis fora de trás do arco** · branch: `inf/move-the-rings-sign-out-from-behind-the-arch-41b8`
  - Arquivos: `scenes/main/game_world.tscn` (a placa ENTREGA DA GUILDA sai de trás do pilar oeste do arco e fica à esquerda do caminho, entre o pad e os obstáculos, virada para o pad) e `tests/scene_ui_contract_tests.gd` (a frente de cada placa é conferida a 3,5 m, não mais a 2 m).
  - Pronto quando: quem sai andando do pad lê a placa inteira, sem pilar nem caixa na frente.
- [ ] **GATE M0 (Playtest humano — Go/No-Go):** limiares da tabela "Gates mensuráveis" (2 duplas novas, explicação ≤60s, circuito ≤5 min, 0 intervenções). Ressalva registrada: o desenho atual testa a vassoura em tela única (P2 sem input a pé/câmera próprios, ver M0.4) — o gate aprova pilotar junto, não andar/embarcar em dupla; isso só é provado no M1/M2. Reprovar = pivotar controle antes do M1.

---

## M1 — Rede + voz *(reestimado: 4–7 semanas; spike cedo, build com dono)*

- [x] **M1.0 — Spike Steam + VoIP + interpolação da vassoura (cedo, timebox registrado)** · branch: `m1/steam-voip-spike`
  - App id Steam: decidido em 24/12/2026 criar só depois do teste com amigos; até lá, app de testes da Valve (480). O que isso deixa sem prova está em `docs/CONTRACTS.md` §7.1.
  - Arquivos: protótipo descartável fora das cenas de produção + decisão registrada em `docs/DEPENDENCIES.md` (transporte Steam escolhido, licença auditada, lib de VoIP, netfox × interpolação manual) e números medidos em `docs/CONTRACTS.md` §7.
  - Pronto quando: 2+ instâncias em redes/NAT reais conectam via Steam relay com convite; VoIP por proximidade inteligível a 2/10 m e atenuado a 25 m com latência ≤300 ms (incl. signaling e NAT simétrico); vassoura interpolada com passageiro sem salto >0,5 m em voo reto sob latência/perda simuladas; RTT/perda/banda do host registrados. **VoIP inegociável:** reprovar a 1ª implementação aciona a contingência dentro do orçamento do M1 — nunca Discord. M1.1/M1.2 só fecham arquitetura depois deste spike.
  - Resultado: GodotSteam 4.24, two-voip v7.0.2 com voz direta entre jogadores, interpolação manual em vez de netfox (`docs/DEPENDENCIES.md`, números em `docs/CONTRACTS.md` §7.1). O relay da Steam com o app 480 ligou duas máquinas sem perda. Protótipo em `tools/m1_0_spike/`. **Ficou para depois:** convite e lobby com contas reais no M1.6; NAT de casa, atraso no Brasil e voz ouvida por pessoas no M1.5/M1.6 e no gate M1.
- [x] **M1.1 — `NetworkManager` (ENet LAN + lobby host/join)** · branch: `m1/network-manager`
  - Arquivos: `autoload/network_manager.gd`, `autoload/network_transport.gd` (interface) e `autoload/enet_transport.gd`; `scenes/main/main_menu.tscn`, `scenes/main/lobby.tscn` e o cenário dos dois, `scenes/main/menu_backdrop.tscn`; testes `tests/network_manager_check.gd` e `tests/menu_lobby_check.gd` no CI, com a base comum `tests/room_check.gd`
  - Pronto quando: menu principal leva ao lobby; host cria sala, cliente entra por IP na LAN, sinais canônicos de `docs/CONTRACTS.md` §5 disparam, e desconexão do cliente não derruba o host. Transporte atrás de interface (ENet hoje, Steam no M1.6) conforme §7. **Lembrete (`docs/DEPENDENCIES.md`):** avaliar `tile-run-instances` (dev-only).
  - Resultado: o jogo abre no menu principal (era a arena do M0, que virou "Treino no mesmo PC"). `tile-run-instances` não foi adotado. Contratos em `docs/CONTRACTS.md` §2.4, §5.1 e §7. **Ficou para depois:** o botão de começar a partida, no M1.2, quando os magos andarem em rede; digitar o endereço só com o gamepad, que o convite do M1.6 dispensa; voltar para o mesmo lugar depois de cair, no M1.7; voltar da arena para o menu, com o menu de pausa do M4.6.
- [x] **M1.2 — Sincronização de 4 magos + `player_input.gd`** · branch: `m1/player-sync`
  - Arquivos: `scenes/main/online_world.tscn` (a partida) e `scenes/main/arena_base.tscn` (o cenário que ela divide com o treino); `scenes/player/wizard_crew.gd` (as mensagens), `scenes/player/movement_referee.gd` (o que o host aceita), `scenes/player/remote_wizard.tscn` (o mago dos outros); `autoload/body_snapshot.gd` e `autoload/snapshot_buffer.gd` (saiu do protótipo do M1.0); botão "Começar" em `scenes/main/lobby.tscn`; teste `tests/player_sync_check.gd` no CI, com `tests/sync_probe.gd` em cada jogo
  - Pronto quando: 4 instâncias veem os 4 magos se movendo com predição local só do próprio personagem; input de cliente nunca move corpo alheio (autoridade §7). **Lembrete (`docs/DEPENDENCIES.md`):** o spike M1.0 não adotou `foxssake/netfox`; só reabrir se a predição do próprio mago precisar de rollback. Adaptar padrão `HandshakeSpawner` (cliente só recebe spawns após carregar a cena).
  - Resultado: o host aperta "Começar" no lobby e os quatro caem na mesma arena; quem entra na sala depois vai direto para ela. Contratos em `docs/CONTRACTS.md` §5.1, §7.2 e §12. `MultiplayerSpawner` e `MultiplayerSynchronizer` não foram usados: enviariam o estado sem o host conferir e sem a suavização da §7.1. `player_input.gd` não mudou, porque a rede não lê teclas. **Ficou para depois:** a vassoura na partida em rede, no M1.3; as caixas, no M1.4; voltar para o mesmo lugar depois de perder a conexão, no M1.7; ajudar um amigo tombado em rede, no M2.9; sair da arena para o menu, no M4.6.
- [x] **M1.3 — Vassoura host-autoridade + assentos dinâmicos (2–4)** · branch: `m1/broom-network`
  - Arquivos: replicação em `scenes/vehicles/broom.tscn`, tabela de assentos do GDD §3.2 como dados
  - Pronto quando: grupo de 2, 3 e 4 embarca com a divisão de eixos/verbos da tabela do GDD §3.2 — incluindo **troca de assento em voo** (`broom_seat_swap`, encaixe magnético, inércia fora do assento), **Escudo** frontal (assento 3 no trio, assento 3 no quarteto) e **Isca** arremessável (assento 4); passageiros travados no assento; clientes interpolam a vassoura dentro dos limiares do gate M1; estados de input de `docs/CONTRACTS.md` §2.3 testados por transição. **Lembrete (`docs/DEPENDENCIES.md`):** decisão netfox × manual já tomada no spike M1.0 — aqui só integra.
  - Resultado: a vassoura está na partida em rede, com 2 a 4 assentos conforme quem está na sala. `scenes/vehicles/broom_sync.gd` leva as mensagens, `broom_referee.gd` decide no host, `seat_swaps.gd` combina as trocas, `broom_shield.gd` e `bait.tscn` são o Escudo e a Isca, `scenes/player/input_gate.gd` separa os estados de input. Contratos e números em `docs/CONTRACTS.md` §2.3, §4.1 e §7.3: a maior correção medida foi 0,014 m, com limite de 0,5 m. Quatro magos agora sobem como dois; antes a tripulação pesava como carga. Os magos agora sentam na almofada; antes flutuavam 0,38 m acima dela. **Ficou para depois:** guincho, Buzina Arcana, caixas em rede e segurar carga escorregando, no M1.4 (até lá o assento 2 da dupla freia na tecla do guincho); a Isca atrair inimigos, no M3.6; cair da vassoura com o chapéu-paraquedas, no M2.9; voltar para o mesmo assento depois de perder a conexão, no M1.7.
- [x] **M1.4 — Guincho de corda falsa (`winch.tscn`, linha visual + mola) + objeto compartilhado + Modo Guindaste/Buzina Arcana** · branch: `m1/winch-spring`
  - Arquivos: `scenes/vehicles/winch.tscn`, `scenes/vehicles/winch.gd`, `scenes/objects/shared_crate.tscn` (caixa física rebocável/carregável — o "1 objeto compartilhado" do gate M1 no GDD §9; o `loot_item` completo vem no M2.6)
  - Pronto quando: operador dispara, engata alvo da layer `winch_target`, reboca com força de mola simulada no host; a caixa compartilhada é vista igual por todos os clientes (host-autoridade, interpolação); nenhuma cadeia física segmentada. **Modo Guindaste** (hover estabilizado sobre claraboias + içamento pelo teto) e **Buzina Arcana** entram aqui, junto do guincho — nunca no M0 (gate do M0 intocado).
  - Resultado: na partida em rede o operador fisga caixas e reboca, a vassoura se prende a um poste para pousar numa emergência, e no Modo Guindaste a dupla tira uma caixa pelo teto rasgado do Mercadinho novo da arena. Quem está a pé pega, arremessa e guarda as mesmas caixas, e o piloto de um quarteto tem a Buzina Arcana. Em `scenes/vehicles/`, `winch.gd` é o gancho, `winch_spring.gd` a mola, `winch_aim.gd` a mira, `broom_crane.gd` o Modo Guindaste e `arcane_horn.gd` a buzina; `scenes/objects/crate_sync.gd` leva as mensagens das caixas. Contratos e números em `docs/CONTRACTS.md` §4.2, §7.3 e §7.5: a caixa solta ficou a no máximo 0,17 m do caminho do host em todos os jogos, com limite de 0,5 m. Quem escorrega entre dois assentos segura a carga do cesto numa batida. Chapéu e barba que passavam da borda da arena caíam para sempre; agora voltam. O treino no mesmo PC não ganhou guincho: ali o P2 segue freando na tecla dele. **Ficou para depois:** a buzina atrair o Fiscal e espantar pombos, no M3.6 e no M3.7; içar um mago caído, no M2.9; o `loot_item` completo, no M2.6; os baús em balão, no M2.11.
- [x] **M1.5 — Spike de VoIP por proximidade** · branch: `m1/voice-spike`
  - Arquivos: em `scenes/voice/`, `proximity_voice.gd` (as mensagens), `voice_microphone.gd` (o microfone do jogador), `wizard_voice.gd` (a voz de cada um dos outros), `voice_hud.gd` e `voice_list.gd` (quem fala), `voice_panel.gd` (os ajustes) e `voice_settings.gd` (o que fica salvo); `scenes/player/wizard_voice_modifier.gd` (chapéu e barba); `addons/twovoip/`, com a decisão em `docs/DEPENDENCIES.md`; teste `tests/voice_check.gd` no CI, com `tests/voice_probe.gd` em cada jogo
  - Pronto quando: VoIP em produção (não só spike): atenuação por distância, corte ao cair no abismo, push-to-talk, mute, **volume por jogador, seleção de dispositivo e permissão de microfone (Windows/Linux)** funcionando; latência/inteligibilidade dentro dos limiares do gate M1 em ≥2 redes diferentes, com relatório curto no PR. **Ir direto no candidato primário `goatchurchprime/two-voip-godot-4` (MIT, Opus+RNNoise+RMS, `docs/DEPENDENCIES.md`) antes de cogitar VoIP cru.** **VoIP espacial é inegociável (GDD v3.2 §0.2):** sem plano B Discord — reprovar troca a implementação dentro do orçamento do M1. Inclui **barba/chapéu vibrando com o RMS do microfone** (GDD §3.6) e legenda de quem fala (base no M2.13).
  - Resultado: na partida em rede cada um fala e ouve os outros pela distância entre os magos. O canto da tela mostra o microfone e quem está falando, e Esc abre os ajustes sem parar o jogo. Entre dois computadores do GitHub, um Linux e um Windows, só pelo relay da Valve, a voz levou de 196 a 228 ms, 240 no pior momento (limite: 300 ms), medidos antes de a vassoura do M1.3 entrar na partida. Contratos e números em `docs/CONTRACTS.md` §7.4. **Limite não cumprido no ENet:** entre dois clientes a voz passa pelo host e leva de 311 a 321 ms, acima dos 300; na Steam ela vai direto de um para o outro (M1.6), com o atraso ainda por medir. **Ficou para depois:** lembrar o volume de cada jogador, no M1.7; juntar o painel ao menu de pausa, no M4.6; casas, microfones e ouvidos de pessoas, no gate M1.
- [ ] **M1.6 — Camada Steam P2P/relay** · branch: `m1/steam-p2p`
  - Arquivos: addon em `addons/godotsteam/`, `autoload/steam_transport.gd` atrás da interface do M1.1, lista de amigos em `scenes/main/invite_list.tscn`, `scenes/main/invite_exit.gd` na `arena_base.tscn`, mensagens do menu em `scenes/main/menu_status.gd`; testes `tests/steam_invite_check.gd` e `tests/steam_guests_check.gd` no CI, com a base comum `tests/menu_check.gd` no primeiro
  - Pronto quando: 4 instâncias em redes diferentes (NAT real) conectam via Steam relay sem abrir porta, **com convite via overlay/amigos** como fluxo principal (IP só dev); ENet continua funcionando para dev LAN. **Obrigatório antes de qualquer playtest externo.** A escolha `expressobits/steam-multiplayer-peer` × GodotSteam `4.24` e a auditoria de licença já foram decididas no spike M1.0 (`docs/DEPENDENCIES.md`) — aqui integra-se a decisão com o app de testes da Valve (480) enquanto não houver app id próprio.
- [ ] **M1.7 — Desconexão, rejoin e fim de sessão** · branch: `m1/disconnect-rejoin`
  - Arquivos: tratamento em `autoload/network_manager.gd`, UI mínima de erro/reconexão
  - Pronto quando: cliente que cai volta para o assento dele na mesma noite usando **identidade estável** (SteamID/token local, formato registrado em `docs/CONTRACTS.md` §7 — `peer_id` não identifica ninguém) em ≤60s; build de versão incompatível é recusada com mensagem clara; host que cai encerra a sessão com mensagem clara (sem host migration no MVP, §7).
- [ ] **M1.8 — Build distribuível mínimo + distribuição para amigos (dono antes do gate de diversão)** · branch: `chore/build-distribuivel`
  - Dono: agente executa build/canal; **Matheus** aprova app id/marca e cada distribuição externa. Arquivos: `export_presets.cfg` mínimo (Windows D3D12 + Linux Vulkan, templates 4.7.2-stable), `application/config/version` no `project.godot`, script de build de clone limpo, canal registrado (zip versionado enquanto não houver app id próprio).
  - Pronto quando: amigo fora da LAN instala e entra na sessão só com o convite/link, sem passo manual do dev; versão visível na tela e conferida na conexão. O M4.9 endurece (QA pré-demo/Shader Baker) — não cria do zero. Sem este item, gate M1 e gate de diversão não têm como rodar.
- [ ] **GATE M1 (Playtest humano — Go/No-Go):** limiares da tabela "Gates mensuráveis" (4 instâncias, ≥2 NAT reais, 20 min, RTT/perda/VoIP medidos). VoIP espacial funcionando é critério do gate, não opcional; reprovar VoIP troca a implementação, nunca assume Discord.

---

## M2 — Loop completo

- [ ] **M2.1 — `GameManager` + `EconomyManager` + testes de lógica pura** · branch: `m2/core-managers`
  - Arquivos: `autoload/game_manager.gd`, `autoload/economy_manager.gd`, `tests/run_tests.gd`
  - Pronto quando: ciclo de 3 noites, cota escalada por grupo (Ciclo 1: 900/1.150/1.300 p/ 2/3/4 jogadores), Taxa de Vistoria (0/100/200/320) e resgate escalonado (60/75/90/110) como dados, sinergias v3.2 (Tomo Comum 1,0 / **Edição Pura 1,65** / **Fusão Anômala 1,35** — 3 cópias iguais = 231 > 210), página arrancada com **escolha de qual cópia arrancar** e custo exibido (teto 2 equipadas) e valor decrescente de cópias (100/60/40%) cobertos por testes headless verdes no CI. Números são hipótese a recalibrar com telemetria no M3.11. **Antes de fechar este item**, registrar em `docs/CONTRACTS.md`/`.tres` os números que o GDD não travou — valor base por magia (modelo §6.1 usa ~70), preços de cosméticos e de equipamentos além da vassoura — como decisão aprovada, não inventados dentro do PR de código. Receita por tamanho de grupo é hipótese declarada até a telemetria do M3.11.
- [ ] **M2.2 — Save/persistência local** · branch: `m2/save-system`
  - Arquivos: `autoload/save_manager.gd` (schema em `docs/CONTRACTS.md` §8)
  - Pronto quando: saldo, páginas guardadas, cosméticos e upgrades sobrevivem a fechar/abrir o jogo; save corrompido ou de versão antiga não trava o boot (fallback + backup). Decisão registrada neste item: export/import manual do save entre hosts **ou** limitação "progressão mora no host" declarada para o gate de diversão (`docs/CONTRACTS.md` §8).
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
- [ ] **GATE M2 (Playtest humano — Go/No-Go):** limiares da tabela "Gates mensuráveis" (2 grupos novos, ciclo completo, 0 ajudas/bloqueios, noite ≤15 min na 2ª tentativa).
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
- [ ] **M2.9 — Queda recuperável + mãos completas em rede (GDD §3.1/§3.2)** · branch: `m2/fall-and-hands`
  - Pronto quando: quem cai abre chapéu-paraquedas (6s), pode pingar e ser içado pelo guincho de graça, ou reaparece na vassoura em 8s pagando o resgate do ciclo (60/75/90/110) com o item segurado caindo no mundo a −20% de integridade; segurar leve (1 mão) × pesado (2 mãos, salto reduzido), carregamento compartilhado por 2 restaura velocidade/estabilidade, arremesso carregado, aliado puxa o caído cortando o tombo pela metade, estamina/ofegância e escalar borda baixa — tudo host-autoridade.
- [ ] **M2.10 — Terminais da Ilha-Base: Mapa Estelar, Terminal/Balança, Espelho (GDD §4.1)** · branch: `m2/hub-terminals`
  - Pronto quando: grupo escolhe 1 de 3 rotas no Mapa Estelar (modificadores/risco legíveis, mesma escolha em todos), Terminal da Guilda + Balança Arcana diegéticos visíveis a todos (cota, sinergia, custo da página arrancada antes de confirmar) e Espelho equipa chapéu/barba; nenhum menu em tela cheia durante a ação.
- [ ] **M2.11 — Travessia aérea gameplay (GDD §4.3)** · branch: `m2/aerial-crossing`
  - Pronto quando: travessia de 45–60s com anéis de corrente que impulsionam quem alinha, destroços giratórios com colisão que balança/derruba chapéu, baús em balão pescáveis pelo guincho e rajadas telegrafadas (aviso visual/sonoro antes da força) — sem embaralhar controles. Arte final da travessia segue no M4.5.
- [ ] **M2.12 — Itens de uso duplo (6 funções) + piscina de spawn (GDD §3.5)** · branch: `m2/dual-use-items`
  - Pronto quando: Monitor CRT (pesado/desequilibra), Registradora (ruído ao carregar), Gerador (liga painéis/portas, zumbido), Extintor (propulsão, −15% valor/s), Torradeira (luz/atordoa, barulhenta) e Buzina de Caminhão (atrai Fiscal) funcionam em rede; piscina de spawn gera 6–10 itens/noite com 1–3 destaques de uso duplo e maioria de sucata comum 15–45 (média ~35/item conferida em teste).
- [ ] **M2.13 — Comunicação acessível base: ping wheel, saudação, legendas (GDD §3.6/§7)** · branch: `m2/accessible-comms`
  - Pronto quando: roda de pings/emotes com saudação arcana dentro dela (sem ação nova), legenda de quem fala e de sons críticos (tombo, buzina, Fiscal, quebra) legíveis com mouse e gamepad — quem não pode/não quer falar joga junto. Polimento final segue no M4.6/M4.7.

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
  - Pronto quando: os 6 modificadores do GDD §4.2 funcionam com efeito real, não só `.tres` — Apagão (só lanternas/torradeiras), Bandos de Pombos, Fiscal em patrulha reforçada, Loot Frágil Valioso (+50% valor, −50% integridade), Ventania (rajadas na travessia/bordas) e Câmara Fria Aberta (mais loot, Manequins ativos) — sorteados 1–2 por noite no Mapa Estelar, iguais em todos os clientes, conforme schema §4.
- [ ] **M3.5 — 4ª magia: Ímã Caótico** · branch: `m3/magnet-spell`
  - Arquivos: `data/spells/` (`.tres`), efeito consultando layer `metal_magnetic`
  - Pronto quando: puxa loot metálico, carrinhos e minas num raio de 10m com autoridade do host.
- [ ] **M3.6 — `NoiseSystem` + `BaseEnemy`** · branch: `m3/noise-and-enemy-base`
  - Arquivos: `autoload/noise_system.gd`, `scenes/enemies/base_enemy.tscn`
  - Pronto quando: pulsos de ruído com os raios do GDD (buzina 25m, quebra 15m, registradora 12m, torradeira/transcrição 10m, corrida 6m) chegam ao grupo `noise_listeners`; teste headless cobre alcance e atenuação.
- [ ] **M3.7 — Pombo Mutante + Fiscal da Guilda** · branch: `m3/pigeon-and-inspector`
  - Arquivos: `scenes/enemies/variants/` (2 cenas derivadas de `base_enemy.tscn`)
  - Pronto quando: Pombo dá rasantes em chapéus/barbas soltos e itens brilhantes, rouba e foge para ninho elevado recuperável (Empurrão/arremesso/escalada); Fiscal patrulha, persegue quem carrega Grimório/loot valioso, carimba apreensão (derruba tudo das mãos + tombo) e reage a ruído via `NoiseSystem` (percepção auditiva formal, não script solto).
- [ ] **M3.8 — Manequim de Vitrine + Sombra de Fenda** · branch: `m3/mannequin-and-shadow`
  - Arquivos: `scenes/enemies/variants/` (2 cenas)
  - Pronto quando: Manequim congela só por LOS da cabeça do mago (raycast layers 1/6/10, cone ~100°, até 35 m, nunca frustum da câmera), sem LOS move-se rápido com som seco e aplica agarre de susto + arremesso; Sombra de Fenda surge ao zerar o timer, atravessa paredes forçando evacuação e só pode ser atrasada com luz.
- [ ] **M3.9 — 3 armadilhas (Ventilador, Mina de Mola, Esteira)** · branch: `m3/traps`
  - Arquivos: `scenes/traps/` (3 cenas)
  - Pronto quando: cada armadilha afeta magos, chapéus e loot conforme matriz de colisão §1, sincronizada pelo host.
- [ ] **M3.10 — 2 puzzles cooperativos do MVP (GDD §4.4)** · branch: `m3/coop-puzzles`
  - Arquivos: `scenes/traps/weight_plate_door.tscn` (placas de peso + porta temporizada), `scenes/traps/launch_seesaw.tscn` (gangorra de lançamento)
  - Pronto quando: placas respondem a magos e a loot pesado empilhado, porta fecha no timer sincronizado pelo host; gangorra arremessa o colega até o altar elevado com física do host e leitura cômica (sem dano letal).
- [ ] **M3.11 — Customização chapéu/barba + telemetria de economia + Expedição Diária (seed)** · branch: `m3/cosmetics-and-telemetry`
  - Arquivos: `data/cosmetics/cosmetic_data.gd`, registro local de métricas de sessão (sem envio externo)
  - Pronto quando: cosméticos persistem no save (§8), voam no tombo e podem ser roubados; telemetria local registra receita/noite **separando duplas/trios/quartetos** para recalibração da cota v3.2 (meta 65–75% de aprovação no Ciclo 1); **Expedição Diária da A.R.C.A.** com seed global por data UTC no Mapa Estelar (placar Steam é item separado/opcional no M4, não bloqueia). Rádio Fenda FM + post-its do Barnabé como camada diegética barata (GDD §1.2.1).
- [ ] **GATE M3 (Playtest humano — Go/No-Go):** limiares da tabela "Gates mensuráveis" (seed determinística 100/100, sessão de 30 min, comédia/susto relatados por ≥2/3 dos grupos; Ciclo 1 em 65–75% só declarado com n ≥ 20 grupos).
- [ ] **GATE DE DIVERSÃO (playtest com amigos — marco principal):** limiares da tabela "Gates mensuráveis" (≥3 grupos sem dev, ≥2/3 voltam/pedem 2ª sessão em 7 dias, ≥75% "jogaria de novo amanhã?"), usando a build distribuível do M1.8. Pergunta-norte: **é divertido a ponto de querer jogar de novo e mostrar pra outros?** Se sim, abre o M4 (fase comercial). Se não, itera-se no M3/loop com timebox registrado antes de qualquer gasto comercial (página, cápsula, festivais).

---

## M4 — Fase comercial *(condicionada ao gate de diversão do M3; só entra se o playtest com amigos aprovar)*

- [ ] **M4.1 — Arte final: Magos, Rig, Expressões e Cosméticos** *(fatiado no S0.8: rig/animação por IA é o elo fraco — 1 PR por fatia, sequenciais; regra prática para `.glb` de IA em `M4.1`–`M4.5`: sempre passar por decimate/limpeza, aplicar `Scale (1,1,1)`, pivô na base `(0,0,0)` e conferir UVs do `palette_atlas` no Blender antes do commit)*
  - [x] **M4.1a — Modelo + rig 15–18 ossos + pesos** · branch: `m4/art-wizards-rig` *(antecipado p/ o M0.5 por decisão do Matheus em 23/12/2026; GLB na main pelo PR #20)*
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
  - Pronto quando: zero menu em tela cheia durante a ação; painel de configurações com dono aqui (volume, preset gráfico, sensibilidade em `user://settings.cfg`; remapeamento de teclas é pós-MVP, não prometer), toggle de *camera shake*, tamanho de legendas e clareza das cores de jogador testados com mouse e gamepad; **revisão de coerência visual**: todos os assets gerados por IA em sessões diferentes conferidos contra o palette atlas e o Golden Corner (M2.7e) como âncora — paleta, proporções, chanfro e roughness consistentes, sem asset destoando do conjunto.
- [ ] **M4.7 — Passe Final de Áudio Espacial 3D, Reverb por Módulo e Legendas** · branch: `m4/audio-spatial`
  - Arquivos: mix final em `autoload/audio_manager.gd`, zonas de reverb (`Area3D` corredor vs. câmara fria), catálogo completo de SFX/ambiências OGG (`−16 LUFS`) e legendas de eventos sonoros
  - Pronto quando: todo evento crítico (tombo, buzina, Fiscal, passo do Manequim, Sombra, quebra de item) tem SFX espacial + legenda acessível; zero *clipping* com 4 jogadores + VoIP.
- [ ] **M4.8 — Otimização, Shader Baker (Godot 4.7.2), Presets Gráficos e Profiling** · branch: `m4/optimization`
  - Arquivos: Shader Baker configurado, presets baixo/médio/alto salvos em `user://settings.cfg`, LOD/occlusion culling e relatório de profiling no PR
  - Pronto quando: ≥60 fps (`≤16,6 ms`) em 1080p Preset Médio na GPU alvo (GTX 1060), ≤700 draw calls/vista, ≤1,5 GB VRAM, zero *shader stutter* visível na 1ª partida; preset baixo desliga SSAO e fog volumétrica.
- [ ] **M4.9 — Build Reproduzível Endurecido e QA Pré-Demo** · branch: `m4/export-demo`
  - Arquivos: endurecimento do `export_presets.cfg`/script nascidos no M1.8 (Windows D3D12 + Linux Vulkan, `docs/CONTRACTS.md` §11), dono da localização PT-BR+EN (textos-fonte em PT-BR desde o M1; EN revisado aqui, sem string hardcoded nova fora do catálogo) e checklist de QA
  - Pronto quando: build reproduzível de clone novo nas duas plataformas sem passo manual, 0 crashes críticos, reconexão/save corrompido/gamepad validados, versão e tamanho registrados no PR.
- [ ] **M4.10 — Página Steam, Kit de Clipes e Playtest Fechado (50 grupos)** · branch: `chore/steam-page` *(app id criado depois do teste com amigos; aqui decide-se página pública e marca final — busca USPTO/INPI refeita antes da página; preço US$ 7,99 / R$ 24,99, sem 4-pack, bundles cruzados)*
  - Arquivos/entregas: cápsula gerada por IA (com divulgação de IA no formulário/página do Steam), 5+ screenshots in-game reais, trailer/clipes 15–30s, aviso co-op 2–4, PT-BR+EN
  - Pronto quando: página no ar (momento decidido após o gate de diversão, sem compromisso de data), demo distribuível para 50 grupos externos via Steam P2P sem crash crítico; calendário de referência **condicional** ao gate de diversão: **Witch Fest 22–26/04/2027 → Next Fest 14–21/06/2027 (inscrição até 25/04/2027)** — só vira compromisso se o gate aprovar a tempo; métricas de wishlist/clipe avaliadas antes de Early Access. Placar Steam da Expedição Diária só se sobrar tempo aqui/pós-demo.
- [ ] **GATE M4 (Playtest externo — Go/No-Go):** limiares da tabela "Gates mensuráveis" (50 grupos, ≥95% das sessões sem crash crítico, p95 de frame ≤16,6 ms em 1080p preset médio na GPU alvo declarada).
