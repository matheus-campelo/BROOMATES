# Game Design Document (GDD) — BROOMMATES

| Campo | Especificação |
| --- | --- |
| **Versão do Documento** | 3.2 (MVP Specification — fonte única da verdade; substitui a v3.1 FINAL TRAVADA, preservada no histórico do Git. Não enviar versões anteriores junto) |
| **Título** | **BROOMMATES** (localização PT-BR: *Tomo & Tombo*) |
| **Gênero** | Co-op de ação, exploração e física cômica com horror leve (extraction co-op) — tom 70% comédia / 30% tensão |
| **Jogadores** | **2 a 4 jogadores** online co-op. Solo existe apenas como modo treino/greybox, sem promessa de campanha solo |
| **Engine e Renderer** | Godot 4.7.2-stable (pin exato em `docs/DEPENDENCIES.md`) — Forward+ (GDScript estritamente tipado), com preset gráfico baixo que desliga SSAO e fog volumétrica |
| **Direção de Arte** | Stylized Toy PBR (silhuetas arredondadas, materiais foscos, iluminação quente, AgX) |
| **Perspectiva** | **Terceira pessoa**, a pé e no voo. Sem modo FPS no MVP (pós-MVP) |
| **Plataforma Alvo** | PC (Windows/Linux via Steam) |
| **Referências de Mercado** | *Lethal Company*, *R.E.P.O.*, *RV There Yet?*, *Chained Together*, *Peak*, ***YAPYAP*** (rival temático direto: magos co-op com cota noturna e feitiços por voz, fev/2026 — ver §0.2) |
| **Modelo de Produção** | Desenvolvimento modular assistido por IA em código, testes e scripts; **sem arte humana** — arte 3D, texturas, animações, cápsula, UI e SFX gerados por IA ou derivados de modelos gratuitos modificados por IA, com três travas obrigatórias: (a) divulgação de conteúdo gerado por IA no formulário/página do Steam; (b) asset de terceiros só com licença comercial compatível (CC0/CC-BY ou equivalente; proibido NC/ND e "free for personal use"), com URL, licença e data em `docs/DEPENDENCIES.md` antes do merge do asset; (c) nenhum asset que imite IP de terceiros (checagem visual no PR do asset). Playtest humano como gate de cada marco |
| **Preço Alvo** | **US$ 7,99** base / **R$ 24,99** no Brasil (ajuste manual, PT-BR desde o dia 1). US$ 9,99 / R$ 29,99 só se a demo passar de ~30 mil wishlists antes do lançamento. **Sem 4-pack** (a Valve não permite mais criar pacotes multicópia — ver §0.2); conversão de grupo vem de preço de impulso, bundles cruzados "Complete the Set" com indies parceiros e Steam Playtest com convites. **Sem Passe de Amigo ilimitado** (canibalizaria até 75% da venda em grupo neste preço). Sem microtransações no lançamento |

---

## 0. O que mudou da v2.0 para a v3.0 — e por quê

A v2.0 descrevia três jogos empilhados: extraction FPS com física, veículo cooperativo e horror procedural com 5 biomas. A v3.0 mantém o hook e corta tudo que não prova o hook.

| # | Mudança | Por quê |
| --- | --- | --- |
| 1 | **Assentos escalam com o grupo; upgrade de vassoura é performance, não lugar** | Na v2.0, um grupo de 4 começava com vassoura de 2 lugares e dois jogadores ficavam de fora até juntar 650 moedas. Isso quebrava as primeiras noites, justamente as que decidem se o grupo volta |
| 2 | **Terceira pessoa; FPS fora do MVP** | O mago gordinho toy é o charme visual e o cosmético vendável — em FPS o dono nunca se vê. Manter os dois rigs de câmera é escopo oculto. O Grimório e o Contrato continuam diegéticos: o personagem ergue o objeto e a câmera aproxima sobre o ombro |
| 3 | **Falha é engraçada e recuperável, não punitiva** | Controle dividido + perda de Grimório/loot/noite gera culpa e rage quit, não comédia. Cair da vassoura custa tempo e moedas, não a expedição. O Grimório caído flutua com balão e farol por 60s antes de se perder |
| 4 | **Todo assento tem responsabilidade contínua + verbo ativo** | O antigo Assento 4 ("estabilizador") era um emprego chato. Eixos de voo ficam com 2–3 assentos; o restante é operador tático (guincho, escudo, isca) — dividir o voo em 4 eixos minúsculos é pior que 3 eixos + 1 operador |
| 5 | **Auto-estabilização assistida no voo** | Sem assistência, dois inputs conflitantes viram espiral da morte e o jogo pune quem está aprendendo. A vassoura se autonivela sem input; a comédia vem dos jogadores, não de lutar contra a física |
| 6 | **1 combinação de bioma no MVP: Supermercado × Pós-Apocalíptico** | 5 biomas × intrusos é explosão de assets disfarçada de sistema. Supermercado tem asset barato, leitura instantânea e comédia cotidiana. Variedade no MVP vem de **modificadores de rota**, não de biomas novos |
| 7 | **4 magias, 3 inimigos, 3 armadilhas, 10 módulos** | Conteúdo é o custo real, não sistema. Pombo e Fiscal (os inimigos originais) ficam; Bibliotecária e Mímico saem até o VoIP estar provado |
| 8 | **VoIP por proximidade entra no M1, não no fim** | O jogo depende de comunicação verbal. Sem voz integrada, o grupo usa Discord e qualquer mecânica de voz morre. *(v3.2: VoIP espacial vira **inegociável** — se o spike falhar, troca-se a implementação, não o recurso; ver §0.2)* |
| 9 | **Steam P2P/relay antes do playtest externo** | ENet por IP/porta não atravessa NAT de jogador comum. ENet fica para desenvolvimento local; amigo externo joga via Steam |
| 10 | **Guincho com corda falsa (linha visual + spring), sem cadeia física segmentada** | Corda segmentada simulada em rede é fonte clássica de jitter e explosão física. O jogador vê a corda; a física vê uma mola |
| 11 | **Tombo animado em vez de ragdoll completo no MVP** | Active ragdoll multiplayer é caro e bugado. Queda animada de 1,2–2,0s + chapéu/barba soltando como RigidBody entrega 90% da comédia por 10% do risco |
| 12 | **Economia com modelo de receita, não fórmula solta** | A cota da v2.0 (400/870/1.580) não tinha receita por noite por trás. A v3.1 modela ganho esperado com rampa de novato e calibra a cota para ~65–75% de sucesso no Ciclo 1 |
| 13 | **"Página arrancada": 1 magia pode ser guardada em vez de vendida** | Vender o Grimório toda noite resetava tudo e matava o apego. Guardar uma página custa valor de venda e cria progressão e decisão |
| 14 | **Sem embaralhar controles, sem esquecer âncora** | Tirar o controle do jogador e punir esquecimento de botão não é comédia, é atrito. Âncora é automática ao pousar; eventos podem quebrá-la |
| 15 | **Customização MVP: chapéu + barba** | São os dois slots que voam no tombo e que o Pombo rouba — os únicos com função de gameplay. Óculos, tronco e pés são pós-MVP |
| 16 | **Gates go/no-go com critério de matar/pivotar** | Cada marco tem um teste com gente de fora e um critério objetivo. Se pilotar junto não for divertido em 5 minutos sem tutorial longo, pivota o controle antes de construir o resto |

**O que foi preservado da v2.0:** a vassoura compartilhada por eixos (o hook), o Grimório físico com sinergia temática, acessórios que voam no tombo, itens frágeis que perdem valor, os quatro pilares originais, a direção Stylized Toy PBR e a arquitetura orientada a dados em Godot.

### 0.1 Costuras fechadas na v3.1

| # | Ajuste | Resolução |
| --- | --- | --- |
| 1 | 4 magias × combos × página arrancada | **Magias repetidas contam**: transcrever a mesma magia de novo adiciona carga e entrada de sinergia, com valor decrescente (100% / 60% / 40%) para não farmar o mesmo altar. Edição Pura (3+ do mesmo tema) fica alcançável sem subir para 6 magias. Página arrancada tem teto: biblioteca guarda todas, mas só **2 páginas equipáveis por noite** |
| 2 | Regra dos assentos contradizia a tabela | Regra reescrita: 2–3 assentos nos eixos de voo + operador tático nos grupos de 3–4. Buzina do Assento 1 ganha função real: espanta bandos de pombos e distrai o Fiscal |
| 3 | Itens auditivos sem inimigo auditivo | **Fiscal tem percepção auditiva formal** (sistema de ruído com raios por fonte). Buzina, registradora e quebra de item têm uso real no MVP sem depender de microfone |
| 4 | FPS opcional era escopo oculto | **FPS cortado do MVP**, 100% terceira pessoa. E o Manequim congela por linha de visão da **cabeça do mago**, não pelo frustum da câmera — espiar pelo canto mostra ele se mexendo, não congela ele |
| 5 | Ciclo 1 folgado e queda barata | Receita modelada com rampa de novato (Noite 1 fatura menos), cota do Ciclo 1 sobe para **1.100** e o resgate por teleporte custa **60 moedas** (ser içado pelo guincho continua grátis — o desconto premia o resgate cooperativo). *(v3.2: cota passa a escalar por tamanho de grupo e resgate escala por ciclo — ver §0.2 e §6.2)* |
| 6 | Preço fora da zona de impulso | **US$ 9,99** com 4-pack a US$ 29,99. *(v3.2: **superado** — 4-pack não pode mais ser criado no Steam; preço base vira US$ 7,99, ver §0.2)* |


### 0.2 O que mudou da v3.1 para a v3.2 — e por quê

Refino a partir de relatório externo de mercado/design (dez/2026), com filtro crítico: fato verificável entrou; projeção de modelo fechado (Monte Carlo, estimativas de vendas de terceiros) entrou só como **hipótese a validar em telemetria no M3**, nunca como verdade. Escopo do MVP **inalterado**: 4 magias, 3 inimigos + evento, 3 armadilhas, 10 módulos, 1 bioma.

| # | Mudança | Por quê |
| --- | --- | --- |
| 1 | **4-pack removido do plano comercial** | A documentação oficial do Steamworks estabelece que não é mais possível criar pacotes que concedam múltiplas cópias ("4-packs"); os existentes são legado. Substitutos: preço unitário de impulso, bundles cruzados "Complete the Set" com indies cooperativos parceiros, Steam Playtest com convites de amigos. Sem Passe de Amigo ilimitado a US$ 7,99–9,99 (canibaliza até 75% da venda em grupo) |
| 2 | **Preço base US$ 7,99 / R$ 24,99** | Sem audiência prévia, US$ 7,99 é a faixa de impulso dos hits do gênero; US$ 9,99 / R$ 29,99 só se a demo superar ~30 mil wishlists. Brasil com ajuste manual abaixo da barreira de R$ 29,99 e PT-BR desde o dia 1 |
| 3 | **Engine pinada em Godot 4.7.2-stable** | A linha 4.5 atingiu EOL em 10/12/2026; 4.7.2 tem suporte integral e patch maduro (Jolt padrão, Direct3D 12 no Windows, IKModifier3D, Shader Baker). O 4.8 recém-lançado fica para reavaliação no M3. Bump executado no S0.6, antes de reabrir o M0.1 |
| 4 | **VoIP espacial inegociável; plano B Discord removido** | Chat por proximidade é característica definidora dos hits do gênero e fonte direta de avaliação negativa quando ausente/quebrado. O spike M1.0 escolheu o TwoVoip (Opus+RNNoise); se ele falhar em rede real, troca-se a implementação — não se corta o recurso nem se assume Discord. Cortar inimigo dependente de microfone (Bibliotecária) continua válido |
| 5 | **Economia recalibrada (hipótese, validar no M3)** | Na v3.1, 3 cópias da mesma magia rendiam (100%+60%+40%) × 70 × 1,35 = **189**, menos que um Tomo Comum sem combo (**210**) — sinergia invertida. Novos multiplicadores: **Edição Pura 1,65x / Fusão Anômala 1,35x** (3 cópias iguais = 231 > 210). Cota do Ciclo 1 escala por grupo (**900 / 1.150 / 1.300** para 2/3/4 jogadores; o 1.100 fixo punia duplas). **Taxa de Vistoria da Vassoura** por ciclo (0/100/200/320) contra inflação tardia. Resgate por teleporte escala por ciclo (60/75/90/110), premiando cada vez mais o içamento pelo guincho. Detalhe em §6.2 |
| 6 | **Escolha de qual cópia arrancar** | Na apuração, o grupo escolhe qual entrada sai na Página Arrancada, com o custo real mostrado na Balança Arcana antes de confirmar — arrancar a 2ª cópia (60%) preserva o multiplicador; arrancar a magia única pode quebrá-lo. Decisão tática legítima, não armadilha opaca |
| 7 | ***YAPYAP* no mapa competitivo** | Rival temático direto lançado em fev/2026 (magos atrapalhados, cota noturna, feitiços físicos por voz; 500 mil cópias na 1ª semana). Fraquezas dele são nossa avenida: conteúdo esgotado em 2–3h sem meta-progressão (nossa Página Arrancada), mapas procedurais sem validação (nosso BFS determinístico), reconhecimento de voz impreciso (nossas magias não dependem de microfone). Diferencial nosso: vassoura compartilhada por eixos + Grimório físico + 3ª pessoa toy |
| 8 | **Calendário de lançamento 2027** | A Valve cancelou o Next Fest de fevereiro/2027. Janela: página do Steam cedo (mar/2027, PT-BR+EN, aviso explícito de co-op 2–4), demo pública no **Steam Witch Fest (22–26/04/2027)**, inscrição no **Next Fest de junho (14–21/06/2027)** até **25/04/2027**, lançamento no 3º trimestre de 2027. Não entrar no Couch Co-Op Fest sem modo local na mesma máquina |
| 9 | **Arte por IA/modelos gratuitos (reversão em 22/12/2026)** | Decisão original da v3.2: IA restrita a código revisado, arte/cápsula/UI/SFX humanos ou licenciados. **Revertida por decisão do Matheus em 22/12/2026: não haverá arte humana.** Nova política: arte 3D, texturas, animações, cápsula, UI e SFX gerados por IA ou derivados de modelos gratuitos modificados por IA, com três travas obrigatórias: (a) divulgação de conteúdo gerado por IA no formulário/página do Steam; (b) asset de terceiros só com licença comercial compatível (CC0/CC-BY ou equivalente; proibido NC/ND e "free for personal use"), com URL, licença e data em `docs/DEPENDENCIES.md` antes do merge do asset; (c) nenhum asset que imite IP de terceiros (checagem visual no PR do asset) |
| 10 | **Marca: decisão pendente, fora deste documento** | "BROOMMATES" tem colisão de busca em inglês (livro infantil premiado homônimo etc.). Antes de abrir a página: busca formal USPTO (classe 9) + INPI; se manter, subtítulo diferenciador de SEO; alternativa limpa é *Tome & Tumble* (global) mantendo *Tomo & Tombo* em PT-BR. Decisão do Matheus |
| 11 | **Objetivo: jogo pronto para testar com amigos; comercial depois (22/12/2026)** | Marco principal = jogo jogável completo (fim do M3) + gate de diversão em playtest com amigos. O M4 (arte final, página Steam, festivais) é fase comercial **condicionada** a esse gate: só entra se for divertido. Calendário Witch Fest → Next Fest e preço são referência condicional, não compromisso de data. Detalhe operacional em `docs/PROGRESS.md` |
| 12 | **Conflitos resolvidos na revisão** | **Chapéu-Espírito pós-queda: FORA** — o respawn de 8s/60 moedas com chapéu-paraquedas (§3.2) já cobre a queda sem estado de morte prolongada; no máximo, ping durante o paraquedas. **Saudação dentro da `ping_wheel`** — a tecla V já é `ping_wheel` no `project.godot`; nenhuma ação nova sem paridade de gamepad. **Modo Guindaste + Buzina Arcana entram no M1.4** junto do guincho, não no M0 (não quebrar o gate do M0) |

---

## 1. Visão e Pilares

### 1.1 High Concept

Até 4 aprendizes de mago atrapalhados, com silhueta de brinquedo, dividem o controle físico de **uma única vassoura** — cada assento comanda um eixo do voo — para invadir ilhas flutuantes, registrar magias em um grimório físico e pagar a cota crescente da Guilda antes que a Tempestade Arcana engula tudo.

### 1.2 Elevator Pitch

Para alcançar ilhas cada vez mais valiosas, os jogadores pilotam juntos a mesma vassoura gambiarra, onde o peso da carga desequilibra o voo e um erro de coordenação vira tombo coletivo — com chapéus e barbas voando. Nas ilhas, um supermercado de bairro destruído pelo apocalipse esconde feitiços, loot frágil e ameaças que vão do pombo ladrão de chapéu ao manequim que só se mexe quando ninguém olha. Tudo que importa existe fisicamente no mundo e nas mãos dos personagens.

### 1.2.1 Lore diegética (zero cutscenes, 100% personalidade)

Os jogadores são estagiários reprovados no Exame Prático de Pilotagem — tentaram dividir a taxa da prova pilotando a mesma vassoura sucateada. Para quitar o **F.I.E.S. Arcano** (Fundo de Incentivo ao Estudo de Sortilégios), assinam contrato terceirizado com a **A.R.C.A.** (Agência de Recuperação e Catalogação de Anomalias). A ilha nasceu na **Grande Liquidação Planar**: uma "Queima de Estoque Dimensional" de um atacarejo mundano colidiu com barris de éter vencido e arrancou o hipermercado para o céu. Como os Arquimagos nunca pisaram no mundo comum, objetos triviais impregnados de magia residual são catalogados como artefatos raros: o Monitor CRT é o *"Orbe Cuboide de Luz Fria"*, o fardo de papel higiênico é o *"Pergaminho Macio Imperial"*, o leitor de código de barras é a *"Varinha de Contabilidade Rubra"*.

Três canais diegéticos de custo mínimo, sem texto longo:

- **Rádio Fenda FM:** alto-falantes empoeirados do supermercado misturam música de elevador distorcida com anúncios burocráticos curtos (com legendas) que sinalizam relógio e modificadores sem poluir a tela — *"Atenção estagiários: a A.R.C.A. não reembolsa perda de barba por ataque aviário"*, *"Fechamento da loja em 60 segundos — a Sombra de Fenda iniciará a limpeza do piso"*.
- **Post-its de Barnabé, Estagiário da Turma 42:** dicas curtas escritas à mão na Câmara Fria, nos caixas e na Balança Arcana — tutorial diegético + mistério orgânico (*"Testei quatro caixas no cesto. Escrevo caindo"*).
- **Sátira burocrática nos sistemas:** cota, Taxa de Vistoria da Vassoura, carimbos de fim de noite (§3.6) e a própria Balança Arcana são a Guilda falando com o grupo — comédia corporativa 70% / tensão liminar 30%.

A Fenda como vórtex que funde espaços burocráticos mundanos a fantasia também dá coesão ao Bioma 2 pós-MVP (Castelo Medieval × Cyberpunk nasce como Agência Bancária Feudal-Neon).

### 1.3 Pilares de Design

1. **Interdependência forçada e cômica:** nenhuma tarefa crítica se resolve sozinho e em silêncio. Voar, rebocar, escalar e abrir cofres exige coordenação verbal — e o erro de um gera reação em cadeia visível para todos.
2. **Falha engraçada e recuperável:** errar custa tempo, moedas e dignidade — quase nunca a expedição inteira. A punição sobe só nos tiers altos, quando o grupo já domina o controle.
3. **Fisicalidade e interface diegética:** Grimório, Contrato da Guilda, loot, vassoura e acessórios obedecem à física ou estão nas mãos do personagem. Menu em tela cheia durante a ação é proibido.
4. **Dupla função (ajuda vs. sabotagem):** toda magia e ferramenta útil pode atrapalhar um aliado por acidente ou brincadeira, sem quebrar a progressão.
5. **Contraste toy vs. tensão:** personagens fofos e cenário limpo amplificam a comédia sob luz quente e o estranhamento quando a luz apaga. Proporção alvo: 70% comédia, 30% tensão.

---

## 2. Core Loop

### 2.1 Macro — Cota da Guilda

- Cota financeira a quitar ao fim de cada **ciclo de 3 noites**. Cada ciclo pago sobe a cota e libera tiers de distância/risco no Mapa Estelar.
- **Game over do save:** não pagar a cota despeja o grupo da Ilha-Base (a Guilda desliga a gravidade em sequência cômica). Cosméticos desbloqueados na conta são mantidos.

### 2.2 Meso — Uma Noite (25–35 min por ciclo completo de 3 noites)

1. **Preparação (Ilha-Base):** conferir cota no Contrato, equipar chapéu/barba no Espelho, comprar/consertar vassoura e equipamentos, escolher 1 de 3 rotas no Mapa Estelar (mesmo bioma, modificadores e risco diferentes).
2. **Travessia (45–60s):** pilotar juntos até a ilha, desviando de destroços e rajadas telegrafadas, pescando baús de balão com o guincho.
3. **Raid (8 min):** relógio da Tempestade Arcana correndo. Explorar módulos, transcrever magias, coletar loot frágil, evitar inimigos e armadilhas.
4. **Extração:** voltar à vassoura, prender/carregar o loot e decolar antes de a Sombra de Fenda fechar a ilha.
5. **Apuração:** vender o Grimório na Balança Arcana (com bônus de sinergia), decidir a **página arrancada** e quais itens vender ou guardar, fazer upgrades.

### 2.3 Micro — Segundo a Segundo

Explorar módulo → ler pista visual/sonora de ameaça, puzzle ou altar → coordenar posicionamento e magias → carregar Grimório/loot frágil de volta à vassoura → reagir a imprevistos físicos (tombo, chapéu voando, armadilha, emboscada).

---

## 3. Mecânicas

### 3.1 Personagem, Câmera e Tombo

- **Câmera:** terceira pessoa sobre o ombro, com aproximação ao erguer Grimório/Contrato. Sem modo FPS no MVP: um rig de câmera só, testado direito, vale mais que dois rigs medianos.
- **Locomoção:** `CharacterBody3D`, corrida, salto, agachar, escalar bordas baixas, estamina com barra limpa e ofegância em áudio espacial.
- **Tombo (sem ragdoll completo no MVP):** explosões, impactos acima de limiar, empurrões mágicos e quedas ativam animação de tombo de 1,2–2,0s. Aliado pode puxar o caído e cortar o tempo pela metade.
- **Mãos físicas:**
  - *Segurar leve (1 mão):* poções, Grimório, Contrato — leve redução de corrida.
  - *Segurar pesado (2 mãos):* itens grandes; salto reduzido. Carregamento compartilhado por 2 jogadores restaura velocidade e estabilidade.
  - *Arremessar:* força carrega com o botão; item frágil perde valor no impacto.
- **Acessórios desprendíveis:** ao tombar, **chapéu** e **barba** têm chance alta de soltar como `RigidBody3D` (garantido em explosão/golpe forte), quicam pelo cenário e qualquer um pode recolher — inclusive o Pombo.

### 3.2 Vassoura Compartilhada

Veículo físico (`RigidBody3D`, autoridade no host) com estética de gambiarra confiável: cabo grosso e torto, palha traseira volumosa, farol quente, assentos de madeira/corda, cesto traseiro e **guincho frontal desde o início** (é parte do hook, não upgrade).

**Regras estruturais:**

- **Lugares = tamanho do grupo (2–4)**, sempre. Assentos são marcadores dinâmicos; upgrade muda estabilidade, carga, velocidade e resistência a vento — nunca quem pode jogar.
- **Cada assento = responsabilidade contínua + 1 verbo ativo.** Os eixos de voo ficam com 2–3 assentos; em grupos de 3–4, o assento restante é o **operador tático** (guincho, escudo, isca, carga) — mirar o guincho e gerenciar a carga é trabalho contínuo, não passageiro. Dividir o voo em 4 eixos minúsculos dilui o controle sem adicionar comédia.
- **Auto-estabilização:** sem input, a vassoura se autonivela e mantém altitude com deriva lenta. Inputs conflitantes geram balanço cômico, não espiral.
- **Acelerador:** segurar voa mais rápido do que andar a pé, sem gastar turbo; soltar volta para a deriva lenta, que ancora sozinha perto do chão. O freio vence o acelerador, e o turbo continua sendo o fôlego curto por cima dele. Assento do acelerador vazio só deriva.
- **Sozinho (Treino Livre, §3.6):** a tecla do acelerador já é a de subir, então a vassoura acelera sozinha longe do chão e volta para a deriva perto dele.
- **Peso importa:** carga pesada de um lado entorta a vassoura e balança o cesto visivelmente.
- **Troca de assento em voo:** permitida, com encaixe magnético no assento. Fora do assento, o jogador sofre a inércia — e pode segurar carga escorregando ou empurrar colega.
- **Queda recuperável:** quem cai abre o **chapéu-paraquedas** (queda lenta por 6s), pode agarrar a corda do guincho e ser içado, ou reaparece na vassoura após 8s ao custo do resgate por teleporte (**60 moedas no Ciclo 1, escalando por ciclo: 60/75/90/110** — ver §6.2; descontadas da apuração se o grupo não tiver saldo) e do item que segurava, que cai no mundo com −20% de integridade e continua recuperável. Durante o paraquedas, o caído pode pingar para o grupo (sem estado de morte/Chapéu-Espírito: a queda já é curta e recuperável). Ser içado pelo guincho não custa nada: o preço é do teleporte, não da queda — resgatar o amigo é sempre a opção barata.
- **Âncora automática** ao pousar. Eventos e inimigos podem quebrá-la; esquecer botão, não.
- **Guincho de corda falsa:** gancho disparável com linha visual e constraint de mola. Pesca baús de balão, reboca itens superpesados e prende a vassoura em pouso de emergência. Sem cadeia de corpos simulados.
- **Modo Guindaste (hover estabilizado, entra no M1.4 junto do guincho — não no M0):** o piloto trava a vassoura pairando acima das claraboias do teto rasgado, compensando rajadas, enquanto o operador iça itens pesados direto do corredor e a **Buzina Arcana** pelo teto atrai o Fiscal para longe. Mantém a vassoura protagonista durante a raid inteira (anti "vassoura-táxi") sem quebrar o gate do M0.

**Divisão de controles por tamanho de grupo:**

| Grupo | Assento 1 | Assento 2 | Assento 3 | Assento 4 |
| --- | --- | --- | --- | --- |
| **2** | Direção (yaw/roll) + Acelerador + **Turbo** | Altitude + **Guincho** | — | — |
| **3** | Direção + Acelerador + **Turbo** | Altitude + **Freio/Âncora** | Operador tático: **Guincho + Escudo** frontal | — |
| **4** | Direção + **Buzina Arcana** (espanta pombos, distrai o Fiscal) | Acelerador/Turbo + **Freio** | Altitude + **Escudo** | Operador tático: **Guincho + Isca** arremessável e suporte do Grimório |

**Modelos (upgrade = performance, não lugares):**

| Modelo | Custo | Cesto | Diferença |
| --- | --- | --- | --- |
| Vassoura de Aprendiz | Inicial | 2 slots | Lenta, balança muito, guincho básico |
| Vassoura Reforçada | 500 | 3 slots | +estabilidade, +velocidade, guincho mais forte |
| Caravela Arcana | 1.600 | 5 slots | Gaiola de carga, faróis duplos, resiste a rajadas |
| Vassoura Turbinada | 3.500 | 5 slots | Torque +35%, guincho magnético, tiers extremos (pós-MVP pode virar skin) |

### 3.3 Grimório, Contrato e Página Arrancada

- O grupo começa a noite com um Grimório em branco no cais. É objeto físico com brilho sutil e indicador só a curta distância.
- **Leitura diegética:** segurar e inspecionar ergue o livro aberto nas mãos; a câmera aproxima sobre o ombro mostrando magias gravadas, cargas e valor acumulado. O Contrato da Guilda (tecla de objetivos) levanta a folha rabiscada com cota, valor na base e noite atual — sem pausar.
- **Transcrição:** segurar o Grimório perto da fonte mágica por 3s. A canalização faz luz e som e atrai inimigos próximos. **Magia repetida conta:** transcrever uma magia já presente no livro adiciona 1 carga e uma nova entrada de sinergia do mesmo tema, com valor de venda decrescente por cópia (1ª 100%, 2ª 60%, 3ª em diante 40%) — é assim que Edição Pura (3+ do mesmo tema) é alcançável com 2 magias por tema, sem incentivar farm do mesmo altar. **Cada altar só pode ser transcrito uma vez por noite** — depois da transcrição ele apaga visualmente; cópias da mesma magia vêm de outros altares da ilha. Sem essa trava, clicar 3 vezes no mesmo pedestal renderia 200% × 1,65 de sinergia sem explorar nada.
- **Uso vs. venda:** magia gravada libera cargas naquela noite e soma valor e tag temática ao livro.
- **Página arrancada:** na apuração, o grupo pode guardar **1 magia** do Grimório em vez de vendê-la — a entrada sai do livro **antes** do cálculo de sinergia, então arrancar a página pode quebrar o combo. **O grupo escolhe qual cópia arrancar** quando há repetições, com o custo real exibido na Balança Arcana antes de confirmar (arrancar uma 2ª cópia de 60% preserva o multiplicador; arrancar a magia única pode derrubá-lo). A página vira desbloqueio permanente com 1 carga por noite; a biblioteca guarda todas as páginas já arrancadas, mas só **2 podem ser equipadas por noite** (escolhidas na Ilha-Base). Página repetida de magia já guardada vira +1 carga permanente daquela página, até o teto de 2. É a progressão de longo prazo e a decisão difícil da noite — e o teto de equipadas impede que, com 4 magias no catálogo, a decisão se esvazie no Ciclo 2.
- **Perda recuperável:** Grimório que cai no abismo flutua com balão e farol por **60s** para resgate (guincho, magia ou mergulho de paraquedas). Só depois disso se perde naquela noite — o grupo ainda lucra com itens físicos.
- **Sinergia de venda (MVP, 2 temas em jogo):**

| Combo | Condição | Multiplicador |
| --- | --- | --- |
| Tomo Comum | Sem padrão | 1,0x |
| Edição Pura | 3+ magias do mesmo tema | **1,65x** |
| Fusão Anômala | 2+ magias de cada um de dois temas | **1,35x** |
| Grimório Caótico | 4+ temas distintos | 1,85x (pós-MVP, quando houver 4 temas) |

*(v3.2: na v3.1 Edição Pura era 1,35x e Fusão Anômala 1,50x — inversão que fazia 3 cópias da mesma magia renderem 189, menos que um Tomo Comum de 210. Com 1,65x/1,35x: 3 cópias iguais = 231; Edição Pura 2A+1B = 300,3; em 4 entradas, Pura 2A+2B = 369,6 e Fusão 2C+2P = 378,0 — a ~2% de distância, sem estratégia dominante involuntária. Hipótese a validar em telemetria no M3.)*

### 3.4 Magias do MVP (4)

Cooldown curto ou cargas por raid. Fogo amigo físico sempre ativo, raramente letal de imediato.

| Magia | Tema | Ajuda | Sabotagem cômica |
| --- | --- | --- | --- |
| **Empurrão Telecinético** | Cotidiano | Afasta inimigos, move caixas de puzzle, impulsiona aliado sobre fenda | Derruba colega da borda, lança o Grimório longe |
| **Troca de Lugar (Swap)** | Pós-Apocalíptico | Salva queda, resolve parkour, troca com quem está em perigo | Rouba o assento seguro e deixa o amigo na frente do monstro |
| **Levitação Instável** | Cotidiano | Gravidade reduzida por 6s: saltos longos e resgates | Aliado flutua desgovernado rumo a ventilador/armadilha |
| **Ímã Caótico** | Pós-Apocalíptico | Puxa loot metálico num raio de 10m | Puxa carrinhos, minas e armadilhas metálicas em alta velocidade |

Pós-MVP (nesta ordem de prioridade): Mola Etérea, Piso Sabão, Clone Inflável, Vínculo Arcano, Polimorfia, Glitch de Fase, Choque Estático. Bolha de Silêncio só volta se o VoIP estiver sólido.

### 3.5 Itens, Fragilidade e Uso Duplo

Todo item tem peso, valor base, integridade (0–100%) e função ativa opcional. Colisão acima de 4 m/s desconta integridade com faíscas/lascas estilizadas e popup breve do valor perdido. A 0%, vira sucata.

| Item | Valor | Função dupla |
| --- | --- | --- |
| Monitor CRT Dourado | 320 | Pesado, 2 mãos ou guincho, desequilibra a vassoura |
| Caixa Registradora Dourada | 260 | Barulhenta ao carregar; atrai o Fiscal |
| Gerador Portátil | 220 | Liga painéis/portas; zumbido denuncia posição |
| Extintor Arcano | 90 | Propulsão improvisada; cada segundo de uso −15% do valor |
| Torradeira Amaldiçoada | 70 | Ilumina sala escura, atordoa inimigo pequeno; muito barulhenta |
| Buzina de Caminhão | 40 | Atrai o Fiscal (percepção auditiva) para longe do portador do Grimório — ou assusta amigo no escuro |
| Sucata comum do supermercado | 15–45 | Sem função ativa: latas vencidas, peças quebradas, engradados, baterias. É a piscina de spawn majoritária do loot |

**Piscina de spawn de loot (regra de economia):** os itens de uso duplo acima são os destaques da noite (1–3 por ilha), não o loot padrão. A maioria dos 6–10 itens coletáveis vem da **sucata comum (15–45 moedas)**, de forma que a média por item fique em ~35 moedas, como projeta o modelo da Seção 6.1. Se a tabela de spawn só tiver itens de 70–320, o loot sozinho estoura a cota e mata a pressão do ciclo.

**Onde fica a melhor peça:** depois do sorteio das peças e dos lugares, a melhor peça solta troca de lugar com a que caiu na sala mais arriscada entre as sorteadas.
A câmara fria e o escritório do gerente/cofre são as mais arriscadas, o estacionamento é a menos, e a peça atrás da porta do gerador fica fora da troca.

### 3.6 Expressividade social e retenção (barato, feito para clipe)

- **Barba e chapéu vibram com o RMS do microfone** de cada jogador (entra com o VoIP no M1.5): grito na Câmara Fria vira leitura imediata mesmo em clipe mudo.
- **Carimbos burocráticos de fim de noite** no verso do Contrato: premiações automáticas cômicas (*"Mão de Alface"* por maior perda de integridade, *"Calvo de Guerra"* por mais acessórios perdidos, *"Passageiro Clandestino"* por menor uso dos controles).
- **Saudação arcana dentro da `ping_wheel`** (ergue o chapéu com cornetinha de bolso): a tecla V já é `ping_wheel` — nenhuma ação nova sem paridade de gamepad.
- **Expedição Diária da A.R.C.A.** (M3/M4): seed global rotativa a cada 24h (data UTC) no Mapa Estelar, reaproveitando a geração determinística — retorno recorrente sem bioma novo. **Placar online via Steam Leaderboards é item separado e opcional (M4/pós-demo)**, não bloqueia a seed diária.
- **Ilha-Base em Treino Livre solo:** abrir o jogo sozinho carrega direto a Ilha-Base com vassoura simplificada de piloto único, alvos de guincho e atalho de convite Steam/Discord. Expedições continuam co-op estrito 2–4, com aviso cristalino na página da loja — minimiza reembolso e avaliação injusta de quem compra sozinho.

---

## 4. Mundo: Ilha-Base, Ilha do MVP e Travessia

### 4.1 Ilha-Base (Lobby)

Cena fixa em fim de tarde acolhedor, playground físico entre noites: cais de decolagem (praticar voo e guincho), Terminal da Guilda + Balança Arcana (tela diegética 3D visível a todos), Mapa Estelar (3 rotas com modificadores), Espelho (chapéu/barba) e mini-arena de testes com abismo seguro.

### 4.2 Bioma do MVP: Supermercado de Bairro × Pós-Apocalíptico

Corredores de prateleiras gorduchas tombadas, poças ácidas estilizadas, teto rasgado, carrinhos enferrujados como pontes, câmara fria escura (a zona de terror), estoque, caixas registradoras e doca de carga. Uma gramática visual só, bem executada, vale mais que cinco biomas medianos.

**Geração semi-procedural por seed:** 10 módulos `.tscn` (pouso no estacionamento, entrada, 3 variantes de corredor, câmara fria, estoque, arena dos caixas, escritório do gerente/cofre, doca) encaixados por grafo de conectores (`Marker3D`), com validação de conectividade por BFS a partir do pouso e pelo menos 1 cofre/altar em extremidade. Sockets de prop/armadilha/loot/puzzle preenchidos pela seed. Mesma seed = mesma ilha em todos os clientes (só o inteiro viaja pela rede).

**Variedade sem bioma novo — modificadores de rota** (o Mapa Estelar sorteia 1–2 por noite): Apagão (só lanternas e torradeiras), Bandos de Pombos, Fiscal em patrulha reforçada, Loot Frágil Valioso (+50% valor, −50% integridade), Ventania (rajadas na travessia e nas bordas), Câmara Fria Aberta (mais loot, Manequins ativos).

**Risco paga:** cada ponto de risco da rota acima do primeiro vale 25% a mais em cada peça (1,00 / 1,25 / 1,50), por cima do que os modificadores já fazem, e o Mapa Estelar mostra o ganho junto do risco.

### 4.3 Travessia Aérea (45–60s)

Anéis de corrente ascendente (impulso se alinhar), campos de destroços flutuantes girando devagar (impacto balança e pode derrubar chapéu/passageiro distraído), baús em balões pescáveis com guincho, rajadas de vento **telegrafadas** com aviso visual/sonoro. Sem embaralhar controles: a comédia é dos jogadores.

### 4.4 Puzzles Cooperativos (2 no MVP)

- **Placas de peso e porta temporizada:** dois mantêm interruptores (ou empilham loot pesado) enquanto os outros correm o corredor de armadilhas.
- **Gangorra de lançamento:** um sobe na ponta baixa, dois saltam na alta e arremessam o colega até o altar elevado.

Pós-MVP: orbe instável com ventiladores, escalada por vínculo.

---

## 5. Inimigos e Armadilhas

Base comum `BaseEnemy` com FSM (`IDLE`, `PATROL`, `INVESTIGATE`, `CHASE`, `ATTACK`, `STUNNED`) e silhueta toy legível.

### 5.1 Inimigos do MVP (3 + evento)

| Inimigo | Comportamento | Contramedida |
| --- | --- | --- |
| **Pombo Mutante Gigante** (cômico) | Rasantes mirando chapéus, barbas soltas e itens brilhantes. Rouba e foge para ninho elevado | Empurrão Telecinético, arremessar item, escalar ao ninho e recuperar |
| **Fiscal da Guilda Sombria** (comédia/ação) | Patrulha com prancheta brilhante; persegue quem carrega Grimório/loot valioso e carimba apreensão: derruba tudo das mãos + tombo. **Percepção auditiva:** investiga o último ruído alto que ouvir (ver sistema de ruído abaixo) quando não está em perseguição | Ímã de carrinhos no caminho, trancar em módulo, buzina/isca barulhenta para atraí-lo para longe do portador do Grimório |
| **Manequim de Vitrine** (terror) | Imóvel enquanto **qualquer mago tiver linha de visão direta da cabeça** até ele (raycast da cabeça + cone de encarada de ~100°, até 35m). O frustum da câmera **não** congela: espiar pelo canto em 3ª pessoa mostra o Manequim se mexendo — o que é o susto certo, e força o jogador a se expor para travá-lo. Sem linha de visão, move-se rápido com som seco de plástico, para atrás do jogador e aplica agarre de susto + arremesso | Um mantém contato visual de verdade andando de costas enquanto o grupo coleta e fecha portas |
| **Sombra de Fenda** (evento de fim de tempo) | Surge quando o relógio zera; atravessa paredes devagar forçando evacuação | Fugir e decolar; só pode ser atrasada com luz |

Pós-MVP: Bibliotecária (só com VoIP provado), Mímico de Carrinho.

**Sistema de ruído (MVP, sem microfone):** eventos sonoros emitem um pulso com raio por fonte — buzina 25m, quebra de item 15m, caixa registradora sendo carregada 12m, torradeira disparada 10m, transcrição de magia 10m, corrida 6m. O Fiscal investiga o pulso mais recente dentro do alcance se não estiver perseguindo o portador do Grimório. É o que dá função real à buzina e à isca no MVP; a Bibliotecária, quando vier, pluga no mesmo sistema e adiciona o microfone por cima.

### 5.2 Armadilhas do MVP (3)

Ventilador industrial cíclico (força vetorial em magos, chapéus e loot), mina de mola cômica (arco parabólico com som exagerado) e esteira rolante acelerada rumo a prensa/borda. Pós-MVP: alçapão falso, vidro ultratransparente.

---

## 6. Economia com Modelo

### 6.1 Receita esperada — com rampa de novato

Grupo que já sabe jogar fatura, por noite de Tier 1: magias 340–500 (4–6 entradas × ~70 de base × sinergia média 1,2) + loot físico 180–300 (6–10 itens × ~35, com −15% de dano médio) = **520–800 bruto**, ~80 de custos, **440–720 líquido**. Mas grupo novato não fatura isso na Noite 1: aprende o voo, acha 3 magias, quebra metade do loot. O modelo do Ciclo 1 é por noite:

| Noite | Bruto esperado (mediana) | Custos | Líquido |
| --- | --- | --- | --- |
| 1 (aprendendo) | ~380 | ~60 | ~320 |
| 2 | ~540 | ~80 | ~460 |
| 3 | ~640 | ~90 | ~550 |
| **Ciclo 1** | | | **~1.330** |

### 6.2 Cota calibrada (v3.2 — hipótese a validar em telemetria no M3)

A cota do Ciclo 1 **escala por tamanho de grupo** — com cota fixa, duplas (menos mãos, menos cobertura de busca, mesmo teto físico de carga) eram punidas desproporcionalmente:

| Ciclo | Mult. de rota | Taxa de Vistoria / Resgate | Cota 2 jogadores | Cota 3 jogadores | Cota 4 jogadores | Leitura |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 1,00x | 0 / 60 | **900** | **1.150** | **1.300** | Meta: ~73–78% dos grupos pagando, com folga mediana que mantém a Vassoura Reforçada (500) como conquista suada |
| 2 | 1,18x | 100 / 75 | 1.500 | 1.850 | 2.100 | Exige escolha consciente de sinergia e modificadores; cerca de metade dos grupos passa no limite |
| 3 | 1,38x | 200 / 90 | 1.900 | 2.300 | 2.600 | Exige Página Arrancada bem equipada, combos físicos e quase zero quedas pagas |
| 4+ | 1,60x | 320 / 110 | 2.350 | 2.850 | 3.200 | Alto risco e busca de recorde para grupos experientes |

- **Taxa de Vistoria/Manutenção da Vassoura** (0/100/200/320 por ciclo, cobrada na apuração do ciclo): contrapartida de custo operacional contra a inflação tardia — sem ela, rotas avançadas + Vassoura Reforçada esvaziavam a tensão dos Ciclos 2–4. Coerente com a sátira burocrática da Guilda.
- **Resgate por teleporte escalonado** (60/75/90/110): içar pelo guincho continua grátis e fica relativamente mais barato a cada ciclo.
- A pressão da Noite 3 vem de duas fontes somadas: fechar a cota **e** juntar para o upgrade. Se o grupo já bateu a cota na Noite 2, a Noite 3 continua valendo pela vassoura e pela página arrancada.
- **Estes números são hipótese de pré-produção, não verdade:** o M3 mede receita real por noite separando duplas, trios e quartetos (e Noite 1 de grupo novo) e recalibra para 65–75% de aprovação no Ciclo 1 antes de qualquer conteúdo novo.

### 6.3 Customização

MVP: **chapéu** (pontudo gigante, cone de trânsito, chapéu de chef, balde furado, cartola) e **barba** (clássica volumosa, bigode postiço enorme, trançada curta) — os slots que voam, são roubados e aparecem no clipe. Comprados com excedente ou desbloqueados por conquistas engraçadas ("Perder o Grimório na primeira noite"). Cor de destaque por jogador (azul/vermelho/amarelo/verde) no poncho curto. Pós-MVP: óculos, tronco, pés com som de passo. Sem mantos longos nem simulação de tecido, nunca.

---

## 7. Direção de Arte e Áudio (resumo operacional)

- **Silhuetas gordinhas e legíveis**, bordas chanfradas, smooth shading. Mago "feijão atarracado": 2–2,5 cabeças de altura, braços curtos, mãos de luva, rosto mínimo (olhos-ponto, boca "o"). Um esqueleto base de 15–18 ossos para os 4 jogadores; chapéu/barba em `BoneAttachment3D` que soltam como RigidBody.
- **Materiais foscos:** `StandardMaterial3D` com roughness 0,70–0,92, metallic ~0 (só fivelas/guincho). Color Palette Atlas para props; triplanar com ruído sutil para cenário grande. Sem textura fotográfica, sem UV complexo.
- **Luz:** `WorldEnvironment` com tonemap **AgX**, `DirectionalLight3D` quente `#FFF1D6`, céu procedural para preenchimento, SSAO de raio curto, fog suave separando ilhas, glow contido (farol, magia, neon). Preset baixo desliga SSAO/fog volumétrica — Forward+ precisa rodar a 60 fps em PC médio (alvo: GTX 1060 a 1080p).
- **UI mínima:** nome sobre a cabeça (`Label3D`), retículo discreto, barras limpas, ícones de atalho. Loja/mapa/cota em terminais 3D.
- **Áudio espacial 3D** com reverberação por módulo; sons táteis exagerados para tombo, mola, chapéu caindo e item quebrando; na câmara fria a trilha some e sobra zumbido elétrico e respiração.
- **VoIP espacial por proximidade — requisito inegociável** (sem plano B Discord): atenuação por distância, corte ao cair no abismo, push-to-talk, mute e volume por jogador; barba/chapéu vibram com o RMS do microfone (§3.6). Se a implementação escolhida no spike M1.0 (TwoVoip) falhar em rede real, troca-se a implementação, não o recurso. **Acessibilidade:** roda de pings/emotes e legendas de sons importantes, porque jogo dependente de voz exclui quem não pode/não quer falar.

---

## 8. Arquitetura Técnica (Godot 4)

- **Tipagem estática** em todo `.gd`; dados em `Resource` (`.tres`): `SpellData`, `ItemData`, `BroomData`, `CosmeticData`, `RouteModifierData`.
- **Multiplayer host-autoridade:** clientes enviam input; host simula vassoura, guincho (mola), Grimório, itens, acessórios soltos, inimigos e economia. Predição local só no movimento do próprio personagem; vassoura e objetos com interpolação nos clientes. Passageiros travados na transformação local do assento.
- **Transporte:** ENet em LAN para desenvolvimento, encapsulado em `NetworkManager`; **Steam P2P/relay obrigatório antes de qualquer playtest externo** (NAT). Sem servidor dedicado.
- **Geração determinística:** host envia só a `seed`; cada cliente gera a mesma ilha. BFS valida conectividade antes do spawn; seed inválida incrementa automaticamente.
- **Regras de produção com IA:** um módulo por prompt, scripts de 100–250 linhas, comunicação por sinais, contrato de cena declarado antes do código, greybox já com `WorldEnvironment` final desde o M0 (validar leitura visual e potencial de clipe cedo).
- **Estrutura de pastas definitiva (autocontida — este GDD é o único contexto necessário):**

```text
res://
├── autoload/
│   ├── game_manager.gd          # Estado da partida, ciclo de noites, cota
│   ├── network_manager.gd       # ENet (dev) / Steam P2P (playtest externo), lobby, RPCs
│   ├── economy_manager.gd       # Sinergia do Grimório, página arrancada, loja
│   ├── noise_system.gd          # Pulsos de ruído com raio por fonte (Fiscal ouve)
│   └── audio_manager.gd         # Pool de sons 3D e ambientes
├── data/
│   ├── spells/                  # 4 SpellData .tres (Empurrão, Swap, Levitação, Ímã)
│   ├── items/                   # ItemData .tres (uso duplo + sucata comum 15–45)
│   ├── brooms/                  # BroomData .tres (4 modelos; lugares = tamanho do grupo)
│   ├── modifiers/               # RouteModifierData .tres (apagão, pombos, ventania...)
│   └── cosmetics/               # CosmeticData .tres (só chapéu e barba no MVP)
├── scenes/
│   ├── main/
│   │   ├── main_menu.tscn
│   │   └── game_world.tscn      # WorldEnvironment + Ilha-Base + ilha da noite
│   ├── player/
│   │   ├── wizard_player.tscn   # CharacterBody3D + câmera 3ª pessoa + Skeleton3D + Label3D
│   │   ├── player_input.gd      # Sincronização de inputs do cliente
│   │   └── detached_prop.tscn   # RigidBody3D genérico (chapéu/barba soltos)
│   ├── vehicles/
│   │   ├── broom.tscn           # RigidBody3D + assentos dinâmicos 2–4 + auto-estabilização
│   │   └── winch.tscn           # Guincho de corda falsa (linha visual + mola)
│   ├── objects/
│   │   ├── grimoire.tscn        # Grimório físico + leitura diegética sobre o ombro
│   │   ├── guild_contract.tscn  # Folha da cota erguida na mão
│   │   ├── loot_item.tscn       # Item físico genérico alimentado por ItemData
│   │   └── spell_altar.tscn     # Altar de transcrição (1 uso por noite, apaga depois)
│   ├── world/
│   │   ├── hub_island.tscn      # Ilha-Base (lobby)
│   │   ├── island_generator.gd  # Semi-procedural determinístico por seed + BFS
│   │   └── modules/             # 10 módulos do supermercado .tscn
│   ├── enemies/
│   │   ├── base_enemy.tscn      # FSM compartilhada + NavigationAgent3D
│   │   └── variants/            # Pigeon, Inspector (ouve ruído), Mannequin (LOS da cabeça)
│   ├── traps/                   # Fan, SpringMine, Conveyor
│   └── voice/
│       └── proximity_voice.gd   # VoIP por proximidade (spike no M1)
└── assets/
    ├── environments/
    │   └── base_world_env.tres  # AgX, SSAO, fog, glow (preset baixo desliga SSAO)
    ├── materials/
    │   ├── palette_atlas.png    # Atlas de cores sólidas e gradientes suaves
    │   ├── toy_matte_base.tres  # StandardMaterial3D fosco (roughness 0,70–0,92)
    │   └── triplanar_noise.tres # Triplanar + FastNoiseLite para cenário grande
    ├── models/                  # GLB Stylized Toy PBR (smooth shading, sem UV complexo)
    └── audio/
```

---

## 9. Roadmap com Gates Go/No-Go

Estimativa total até demo pública: **9–14 semanas** de foco, com IA assistindo código e humano fazendo playtest e tuning. Estimativa, não promessa — o M1 é onde ela pode estourar.

| Marco | Escopo | Gate de aceitação (com gente de fora) |
| --- | --- | --- |
| **M0 — Vassoura divertida? (offline, ~1 sem)** | Greybox toy (AgX/SSAO/luz quente), mago em 3ª pessoa, agarrar/arremessar, tombo que solta chapéu/barba, vassoura com 2 grupos de teclas/controles no mesmo PC, auto-estabilização | **Go/no-go do projeto:** 2 pessoas pilotam 5 min sem tutorial longo e riem. Se frustra ou exige explicação >60s, pivota para 1 piloto + operadores antes de seguir |
| **M1 — Rede + voz (~2–4 sem)** | `NetworkManager` (ENet LAN → Steam P2P), lobby host/join, 4 magos sincronizados, assentos, guincho de mola, 1 objeto compartilhado, **spike de VoIP por proximidade** | 4 instâncias em redes diferentes voam juntas sem jitter grave e se ouvem por proximidade. **VoIP espacial é inegociável:** se a implementação falhar, troca-se a implementação — nunca se assume Discord |
| **M2 — Loop completo (~3–4 sem)** | Ilha-Base, 1 ilha fixa montada à mão, Grimório + Contrato diegéticos, 3 magias (Empurrão, Swap, Levitação), itens frágeis + sucata comum (15–45), cota de 3 noites, página arrancada | Grupo sai, voa, grava magia, volta, vende, guarda página, compra upgrade e entra no Ciclo 2 sem ajuda do desenvolvedor |
| **M3 — Variedade e economia (~3–5 sem)** | Geração por seed com 10 módulos, modificadores de rota, Ímã Caótico, Pombo + Fiscal + Manequim, 3 armadilhas, customização chapéu/barba, medição de receita/noite e recalibração da cota | Mesma seed = mesma ilha em todos; sessão de 30 min gera comédia orgânica e 1 susto; Ciclo 1 pago por 65–75% dos grupos testados |
| **M4 — Demo pública** | Arte final toy nos módulos do MVP, página Steam cedo (PT-BR+EN), demo para festival, playtest fechado com 50 grupos, balanceamento | Demo jogável remotamente por estranhos, 60 fps em PC médio, sem crash crítico; wishlist/clipe medidos antes de decidir Early Access. **Calendário:** Witch Fest 22–26/04/2027 (demo) → Next Fest 14–21/06/2027 (inscrição até 25/04/2027) → lançamento 3º tri/2027 |

**Métricas de playtest em todo marco:** tempo até a primeira risada, quedas por noite, taxa de conclusão da raid, sucesso na cota do Ciclo 1, duração da sessão e "vocês jogariam de novo amanhã?" (sim/não sem meio-termo).

### 9.1 Riscos principais

| Risco | Mitigação |
| --- | --- |
| Física da vassoura borrachuda/jitter em rede | Host simula, cliente interpola, passageiro preso ao assento; M1 é gate antes de conteúdo |
| Controle dividido frustra em vez de divertir | Auto-estabilização, queda recuperável, gate M0 com pivô previsto |
| VoIP inviável na primeira implementação | TwoVoip (Opus+RNNoise) escolhido no spike M1.0; se falhar em rede real, troca-se a implementação; VoIP espacial é inegociável — corta-se inimigo dependente de microfone, nunca o recurso |
| Procedural repetitivo ou quebrado | 10 módulos bons + modificadores > 40 módulos medianos; BFS + seed determinística |
| Gênero saturado, descoberta difícil (incl. rival direto *YAPYAP*) | Página Steam cedo PT-BR+EN, demo no Witch Fest → Next Fest jun/2027, clipe da vassoura como marketing, preço de impulso US$ 7,99/R$ 24,99, bundles cruzados (4-pack não existe mais no Steam) |
| IA gera código incompatível entre sessões | GDD + árvore de pastas como contexto fixo, tipagem estática, módulo por prompt |

---

## 10. Fora do MVP (pós-demo, nesta ordem)

1. Segundo bioma (Castelo Medieval × Cyberpunk) e combo Grimório Caótico.
2. Magias restantes e inimigos Bibliotecária/Mímico.
3. Customização completa (óculos, tronco, pés).
4. Ragdoll completo opcional e modo FPS, se rede e performance permitirem — nessa ordem, e só com o rig de 3ª pessoa provado.
5. Modo solo com companheiros de IA — só se a demo provar demanda; não é promessa de lançamento.

Catálogo detalhado pós-MVP (magias, itens, modificadores e inimigos candidatos, já filtrados): [`docs/BACKLOG_POS_MVP.md`](BACKLOG_POS_MVP.md). Nada de lá entra no MVP sem PR `chore/` reabrindo escopo.
