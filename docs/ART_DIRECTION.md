# DIREÇÃO DE ARTE E ARTE TÉCNICA — BROOMMATES

Especificação visual e técnica operacional para **BROOMMATES** (*Stylized Toy PBR* inspirado em **RV There Yet? × YAPYAP**) no **Godot 4.7.2-stable (Forward+)**.  
Fonte superior de design: [`docs/GDD.md`](GDD.md) (v3.2, §7) · Contratos técnicos e orçamentos: [`docs/CONTRACTS.md`](CONTRACTS.md) (§10–§11).

---

## 1. Referências e Pilares Visuais

1. **Silhueta primeiro (*readability* em clipe):** proporções gordinhas e caricatas (mago `~1,6 m`, 2–2,5 cabeças de altura, cabeça grande, braços curtos e mãos de luva). Todo personagem, inimigo e vassoura deve passar no **teste de silhueta preta legível a 25 m** — você identifica Pombo, Fiscal, Manequim e jogador instantaneamente sem ver a cor.
2. **Bordas chanfradas + *smooth shading*:** *bevel* de `1–3 cm` em quinas de móveis, prateleiras e props, com *weighted normals* para capturar *highlights* macios sob tonemap **AgX** sem depender de *normal maps* fotográficos.
3. **100% Stylized Toy PBR fosco — sem *toon outline* preto global:** materiais `StandardMaterial3D` foscos (`roughness` entre **0,70 e 0,92**, `metallic` ~0, exceto fivelas/guincho/metais) com **SSAO de raio curto**. *Rim/highlight* sutil é reservado **apenas** para feedback de interação (Grimório, loot alcançável, altares e terminais).
4. **Política de IA (GDD v3.2 §0.2):** modelos `.glb`, animações, cápsula Steam, ícones/UI artística e SFX finais são **100% humanos ou licenciados** (origem e licença registradas em [`docs/DEPENDENCIES.md`](DEPENDENCIES.md)). IA atua apenas em código, shaders procedurais, bibliotecas de VFX e ferramentas internas.

---

## 2. Paleta Travada (`assets/materials/palette_atlas.png`)

Um único atlas compacto (`512×512` ou `1024×1024`, filtragem *nearest* ou margens generosas entre blocos para evitar *bleeding* de mipmap) organizado em 4 famílias:

| Família | Tons-base | Onde usar |
| --- | --- | --- |
| **Ilha-Base (acolhedor)** | Madeira mel, terracota, creme quente, céu dourado | Cais, mobiliário do lobby, terminal, Balança Arcana |
| **Supermercado Pós-Apoc** | Menta retrô, amarelo mercadinho, vermelho promocional desbotado, concreto/azulejo frio | Gôndolas, caixas registradoras, pisos, paredes, doca |
| **Arcano / Perigo** | Índigo/violeta (altares/Grimório), âmbar quente (faróis/lanternas), verde ácido (poças), coral vivo (armadilhas) | Contraste funcional e leitura imediata de ameaça/objetivo |
| **4 Cores de Jogador** | Azul, vermelho, amarelo, verde (alto contraste) | Poncho curto + ping; reforçado por silhueta de chapéu (acessibilidade para daltonismo) |

- **Superfícies grandes** (pisos, paredes, teto, prateleiras amplas) usam `assets/materials/triplanar_noise.tres` (projeção triplanar + `FastNoiseLite` sutil), eliminando UVs complexos e repetição chapada.
- **Materiais especiais reutilizáveis (`M2.7`):** `emissive_arcane.tres` (altares/runas com glow contido), `glass_stylized.tres` (vitrine/garrafas/CRT) e `acid_puddle.tres` (poças estilizadas com movimento sutil).

---

## 3. Iluminação e 3 Climas (70% Comédia / 30% Tensão)

| Mood | Ambiente | Direção de Luz | Meta de Atmosfera |
| --- | --- | --- | --- |
| **Mood A — Ilha-Base & Travessia** | `base_world_env.tres` (AgX, SSAO curto, céu procedural quente, fog dourada separando ilhas) | `DirectionalLight3D` quente `#FFF1D6` + sombras nítidas | Fim de tarde acolhedor; brilho no farol da vassoura e baús de balão |
| **Mood B — Supermercado Interior** | Mesmo tonemap AgX com contraste mais alto entre sol e sombra | Luz solar filtrada pelo teto rasgado + neons *emissive* (sem abusar de `OmniLight3D`) | Corredores legíveis, sujeira estilizada, leitura clara de armadilhas e loot |
| **Mood C — Câmara Fria (terror)** | `cold_storage_env.tres` (escuridão azul-fria, fog densa curta) | Quase sem luz ambiente; lanternas, Torradeira Amaldiçoada e farol da vassoura guiam a visão | Estranhamento imediato pro Manequim; trilha zerada e foco em áudio espacial |

- **Regra dura de luzes:** no máximo **2 luzes dinâmicas com sombra simultâneas por módulo** para manter 60 fps em 1080p na GTX 1060. Use *emission* + *glow* contido para placas, botões, neons e indicadores.
- **Preset gráfico baixo:** desliga **SSAO** e **fog volumétrica**, preservando AgX, cor quente e leitura das silhuetas.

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
- [ ] **Orçamentos rígidos:**
  - Props / itens / cosméticos: **≤ 5.000 triângulos**
  - Personagens / inimigos / vassoura: **≤ 20.000 triângulos**
  - Módulo de ilha (completo): **≤ 60.000 triângulos**
  - Texturas (atlas): **≤ 1024×1024**
  - Luzes dinâmicas com sombra: **≤ 2 por módulo**
  - Draw calls por vista: **≤ 700**
  - VRAM estimada (1080p Preset Médio): **≤ 1,5 GB**
  - Frame time alvo (GTX 1060, 1080p Preset Médio): **≤ 16,6 ms (60 fps)**
- [ ] **Substituição *drop-in*:** manter `CollisionShape3D`, `collision_layer`/`mask` (`CONTRACTS.md` §1) e `Marker3D` de `module_connectors` idênticos ao greybox.
- [ ] **Import & Git:** versionar `*.import`, `*.uid` e binários via Git LFS (`.gitattributes`).
