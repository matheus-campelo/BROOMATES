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

