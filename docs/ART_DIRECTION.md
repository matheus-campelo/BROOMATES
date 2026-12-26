# DIREÇÃO DE ARTE E ARTE TÉCNICA — BROOMMATES

Especificação visual e técnica operacional para **BROOMMATES** (*Stylized Toy PBR* inspirado em **RV There Yet? × YAPYAP**) no **Godot 4.7.2-stable (Forward+)**.  
Fonte superior de design: [`docs/GDD.md`](GDD.md) (v3.2, §7) · Contratos técnicos e orçamentos: [`docs/contracts/10-assets.md`](contracts/10-assets.md) and [`docs/contracts/11-export.md`](contracts/11-export.md).

---

## 1. Referências e Pilares Visuais

1. **Silhueta primeiro (*readability* em clipe):** proporções gordinhas e caricatas (mago `~1,6 m`, 2–2,5 cabeças de altura, cabeça grande, braços curtos e mãos de luva). Todo personagem, inimigo e vassoura deve passar no **teste de silhueta preta legível a 25 m** — você identifica Pombo, Fiscal, Manequim e jogador instantaneamente sem ver a cor. A folha sai de `verify_assets.py --silhouette` ([`docs/contracts/10-assets.md`](contracts/10-assets.md)).
2. **Bordas chanfradas + *smooth shading*:** *bevel* de `1–3 cm` em quinas de móveis, prateleiras e props, com *weighted normals* para capturar *highlights* macios sob tonemap **AgX** sem depender de *normal maps* fotográficos.
3. **100% Stylized Toy PBR fosco — sem *toon outline* preto global:** materiais `StandardMaterial3D` foscos (valores duros de `roughness`/`metallic` em [`docs/contracts/10-assets.md`](contracts/10-assets.md) §10; metais só em fivelas/guincho) com **SSAO de raio curto**. *Rim/highlight* sutil é reservado **apenas** para feedback de interação (Grimório, loot alcançável, altares e terminais).
4. **Política de IA (GDD v3.2 §0.2, reversão de 22/12/2026):** **não há arte humana.** Modelos `.glb`, animações, cápsula Steam, ícones/UI artística e SFX finais são gerados por IA ou derivados de modelos gratuitos modificados por IA. Travas obrigatórias: (a) divulgação de conteúdo gerado por IA no formulário/página do Steam; (b) asset de terceiros só com licença comercial compatível (CC0/CC-BY ou equivalente; proibido NC/ND e "free for personal use"), com URL, licença e data em [`docs/DEPENDENCIES.md`](DEPENDENCIES.md) **antes** do merge do asset; (c) nenhum asset que imite IP de terceiros — checagem visual no PR do asset.

---

## 2. Paleta Travada (`assets/materials/palette_atlas.png`)

Um único atlas compacto (`512×512`, com margens generosas entre blocos para evitar *bleeding* de mipmap) organizado em 4 famílias:

| Família | Tons-base | Onde usar |
| --- | --- | --- |
| **Ilha-Base (acolhedor)** | Madeira mel, terracota, creme quente, céu dourado | Cais, mobiliário do lobby, terminal, Balança Arcana |
| **Supermercado Pós-Apoc** | Menta retrô, amarelo mercadinho, vermelho promocional desbotado, concreto/azulejo frio | Gôndolas, caixas registradoras, pisos, paredes, doca |
| **Arcano / Perigo** | Índigo/violeta (altares/Grimório), âmbar quente (faróis/lanternas), verde ácido (poças), coral vivo (armadilhas) | Contraste funcional e leitura imediata de ameaça/objetivo |
| **4 Cores de Jogador** | Azul, vermelho, amarelo, verde (alto contraste) | Poncho curto + ping; reforçado por silhueta de chapéu (acessibilidade para daltonismo) |

**Onde fica cada tom.** Cada família é uma linha do atlas e cada tom é uma coluna, com três faixas chapadas: clara, base e escura. Um tom é um ponto UV: `x` da coluna e `y` da faixa.

| Família (`y` clara / base / escura) | `x` 0,125 | `x` 0,375 | `x` 0,625 | `x` 0,875 |
| --- | --- | --- | --- | --- |
| **Ilha-Base** (0,03125 / 0,125 / 0,21875) | Madeira mel | Terracota | Creme quente | Céu dourado |
| **Supermercado** (0,28125 / 0,375 / 0,46875) | Menta retrô | Amarelo mercadinho | Vermelho promocional | Azulejo frio |
| **Arcano / Perigo** (0,53125 / 0,625 / 0,71875) | Índigo/violeta | Âmbar quente | Verde ácido | Coral vivo |
| **Jogador** (0,78125 / 0,875 / 0,96875) | Azul | Vermelho | Amarelo | Verde |

O atlas é desenhado por `tools/palette/make_palette_atlas.gd`: para mudar uma cor, mude o valor lá e rode o script. A posição de um tom não muda, porque os materiais apontam para ela.

- **Superfícies grandes** (pisos, paredes, teto, prateleiras amplas) usam `assets/materials/triplanar_noise.tres` (projeção triplanar + `FastNoiseLite` sutil), eliminando UVs complexos e repetição chapada.
- **Materiais especiais reutilizáveis (`M2.7b`):** `emissive_arcane.tres` (altares/runas com glow contido), `glass_stylized.tres` (vitrine/garrafas/CRT, com bordas fechadas e dois riscos de reflexo) e `acid_puddle.tres` (poças estilizadas com movimento sutil: bolhas que incham e estouram). Como usar cada um: [`docs/contracts/10-assets.md`](contracts/10-assets.md) §10.

---

## 3. Iluminação e 3 Climas (70% Comédia / 30% Tensão)

| Mood | Ambiente | Direção de Luz | Meta de Atmosfera |
| --- | --- | --- | --- |
| **Mood A — Ilha-Base & Travessia** | `base_world_env.tres` (AgX, SSAO curto, céu procedural quente, fog dourada separando ilhas) | `DirectionalLight3D` quente `#FFF1D6` + sombras nítidas | Fim de tarde acolhedor; brilho no farol da vassoura e baús de balão |
| **Mood B — Supermercado** | `market_env.tres` (mesmo tonemap AgX, ambiente 0,42, contraste 1,12 e glow 0,6 próprios) | Luz solar filtrada pelo teto rasgado + neons *emissive* (sem abusar de `OmniLight3D`) | Corredores legíveis, sujeira estilizada, leitura clara de armadilhas e loot |
| **Mood C — Câmara Fria (terror)** | `cold_storage_env.tres` (escuridão azul-fria, ambiente 0,2, fog de profundidade 4–20 m) | Quase sem luz ambiente; lanternas, Torradeira Amaldiçoada e farol da vassoura guiam a visão | Estranhamento imediato pro Manequim; trilha zerada e foco em áudio espacial |
| **Mood B no Apagão** (M3.4a) | `blackout_env.tres` (o céu do Mood B quase sem luz, ambiente azul-noite bem fraco) | Sem sol e sem neon; a lanterna âmbar de cada mago, as lanternas do estacionamento e a Torradeira | A silhueta das prateleiras ainda se lê contra o fundo; fora da luz de alguém, perigo |

- **Tempestade chegando:** no último minuto a luz do Mood B anda aos poucos 35% do caminho até a do Apagão (`storm_darkness`, [`docs/contracts/04-resource-schemas.md`](contracts/04-resource-schemas.md) §4.5). Não há lanterna fora do Apagão, então o corredor tem de se ler sem ela.
- **Regra dura de luzes:** teto de luzes dinâmicas com sombra por módulo em [`docs/contracts/10-assets.md`](contracts/10-assets.md) §10 (meta de performance idem). Use *emission* + *glow* contido para placas, botões, neons e indicadores.
- **Preset gráfico baixo:** desliga **SSAO**, **glow** e **fog volumétrica** (calculado em runtime de cada clima, sem arquivos `_low`; na câmara fria a fog simples fica), preservando AgX, a cor do clima (quente ou fria) e a leitura das silhuetas.
- **Contrato de calibração (os 3 climas, declarado nos `.tres`):** AgX com `tonemap_exposure = 1.0` e `tonemap_white = 1.0` (é o 1,0 que o `dim()` de adaptação assume), SSAO de raio curto `0,7 m` / intensidade `1,1` / detail `0,5` / power `1,5`, glow contido com `glow_hdr_threshold = 1.0` (só emissivo acima de 1,0 floresce). Base e mercado têm a calibração idêntica; o que os separa é só `MARKET_CHANGES` (ambiente, glow, cor da fog, contraste).
- **Escada de emissão com teto:** decorativo 0,2–0,4 · objetivo permanente 0,55–0,9 · interagível alcançável / anel idle 1,2–1,8 (o rim do alvo mirado pulsa nessa faixa) · farol 2,2 · pulso de sucesso ≤ 3,0. Nenhum emissivo novo acima de 3,0 sem registro aqui. Exceções existentes a decidir (não alteradas nesta calibração): `neon_mint` 4,0, `emissive_arcane` 5,0 e `neon_coral` 6,0 — acima do teto e do `MOST_GLOW = 4,0` do `PlainPaint`, logo fora do merge pela paleta; baixar p/ ≤ 4,0 ou registrar a exceção.
- **Ver os climas:** `scenes/vehicles/broom_test.tscn` tem os materiais especiais em props de teste e abre em qualquer clima e preset (`-- --mood=cold --preset=low`). Na partida em rede, o Mood A vira B no fim da travessia, aceso ou no Apagão conforme a rota, e quem entra na câmara fria vê o Mood C e deixa de ouvir a música.

### Golden Corner: as 3 imagens de referência (M2.7e)

Todo lote de arte novo é comparado com estas imagens, tiradas do jogo no preset médio.

| Mood A: o cais | Mood A para B: a travessia | Mood B: o Mercadinho |
| --- | --- | --- |
| ![Mago e vassoura no deque do cais, com cordas, varal de luzes e a vila ao fundo](golden_corner/dock.png) | ![Mago em turbo sobre o mar de nuvens, com a ilha do Mercadinho à frente](golden_corner/crossing.png) | ![Mago copia uma magia no altar em frente ao Mercadinho aceso](golden_corner/market.png) |

---

## 4. Expressividade, VFX e *Juice* ("efeito clipe")

O charme de *RV There Yet?* e *YAPYAP* nasce do movimento exagerado e da reação imediata do mundo:

- **Rosto e corpo do mago:** olhos-ponto com piscar automático, boca mínima em "O" durante tombo/queda/susto, inclinação de esforço carregando item pesado, *squash & stretch* sutil no salto/pouso e **barba/chapéu vibrando com o RMS do microfone** (`M1.5`).
- **Física visível:** cesto da vassoura balançando conforme carga assimétrica; chapéu/barba voando como `RigidBody3D` com quique elástico; popup diegético breve do valor perdido em colisão > 4 m/s.
- **Biblioteca VFX procedural leve (`scenes/vfx/`, criada no `M2.7`):**
  - `vfx_dust_puff.tscn` (passos de corrida, pouso e tombo)
  - `vfx_fragile_impact.tscn` (faíscas/lascas estilizadas em impacto de item frágil)
  - `vfx_broom_turbo.tscn` (fumaça + faíscas/estrelas no turbo da vassoura)
  - `vfx_tumble_stars.tscn` (estrelas cômicas girando sobre a cabeça no tombo)
  - `vfx_altar_channel.tscn` (energia subindo durante os 3s de transcrição do Grimório)
- **Câmera:** micro *camera shake/trauma* proporcional a impactos/explosões, com **toggle obrigatório em Acessibilidade** (`user://settings.cfg`).

---

## 5. Checklist Blender → `.glb` → Godot 4.7.2-stable

Antes de exportar qualquer `.glb` para `assets/models/`:

- [ ] **Escala e orientação:** `1 unidade = 1 metro`, *Apply Scale* (`1, 1, 1`), frente voltada para **`-Z`**, pivô na base do objeto (`y = 0`).
- [ ] **Nomeação:** `snake_case` por categoria (`char_wizard.glb`, `veh_broom_apprentice.glb`, `prop_grimoire.glb`, `enemy_pigeon.glb`, `module_aisle_a.glb`).
- [ ] **Geometria:** chanfros aplicados, *smooth shading* com *weighted normals*, faces invertidas corrigidas, sem n-gons degenerados.
- [ ] **Esqueleto dos magos (único para os 4 jogadores):** **15–18 ossos** com sockets fixos para `BoneAttachment3D`:
  - `HatBone` (chapéu desprendível)
  - `BeardBone` (barba desprendível)
  - `HandR`, `HandL` (itens, Grimório, Contrato)
  - `HeadBone` (alinhamento com `HeadAnchor` — LOS do Manequim)
- [ ] **Sem mantos longos nem simulação de tecido** (trava do GDD §6.3).
- [ ] **Orçamentos rígidos:** triângulos, texturas, luzes, draw calls, VRAM e frame time conferidos contra os valores únicos em [`docs/contracts/10-assets.md`](contracts/10-assets.md) and [`docs/contracts/11-export.md`](contracts/11-export.md) (não repetir aqui).
- [ ] **Substituição *drop-in*:** manter `CollisionShape3D`, `collision_layer`/`mask` (`docs/contracts/01-collision-layers.md`) e `Marker3D` de `module_connectors` idênticos ao greybox.
- [ ] **Import & Git:** versionar `*.import`, `*.uid` e binários via Git LFS (`.gitattributes`).
