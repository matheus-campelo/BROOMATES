# Game Design Document (GDD) — BROOMMATES

| Campo | Especificação |
| --- | --- |
| **Versão do Documento** | 3.1 FINAL TRAVADA (MVP Specification — base fixa de contexto para prompts de IA; não enviar versões anteriores junto) |
| **Título** | **BROOMMATES** (localização PT-BR: *Tomo & Tombo*) |
| **Gênero** | Co-op de ação, exploração e física cômica com horror leve (extraction co-op) — tom 70% comédia / 30% tensão |
| **Jogadores** | **2 a 4 jogadores** online co-op. Solo existe apenas como modo treino/greybox, sem promessa de campanha solo |
| **Engine e Renderer** | Godot 4.3+ — Forward+ (GDScript estritamente tipado), com preset gráfico baixo que desliga SSAO e fog volumétrica |
| **Direção de Arte** | Stylized Toy PBR (silhuetas arredondadas, materiais foscos, iluminação quente, AgX) |
| **Perspectiva** | **Terceira pessoa**, a pé e no voo. Sem modo FPS no MVP (pós-MVP) |
| **Plataforma Alvo** | PC (Windows/Linux via Steam) |
| **Referências de Mercado** | *Lethal Company*, *R.E.P.O.*, *RV There Yet?*, *Chained Together*, *Peak* |
| **Modelo de Produção** | Desenvolvimento modular assistido por IA, com playtest humano como gate de cada marco |
| **Preço Alvo** | **US$ 9,99** (4-pack US$ 29,99; desconto de lançamento pode levar a US$ 7,99 na primeira semana). Sem microtransações no lançamento |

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
| 8 | **VoIP por proximidade entra no M1, não no fim** | O jogo depende de comunicação verbal. Sem voz integrada, o grupo usa Discord e qualquer mecânica de voz morre. Se o VoIP falhar no spike, cortam-se as mecânicas de voz — decisão cedo, não tarde |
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
| 5 | Ciclo 1 folgado e queda barata | Receita modelada com rampa de novato (Noite 1 fatura menos), cota do Ciclo 1 sobe para **1.100** e o resgate por teleporte custa **60 moedas** (ser içado pelo guincho continua grátis — o desconto premia o resgate cooperativo) |
| 6 | Preço fora da zona de impulso | **US$ 9,99** com 4-pack a US$ 29,99. Quatro amigos topando juntos no sábado à noite é a conversão que importa |


---

## 1. Visão e Pilares

### 1.1 High Concept

Até 4 aprendizes de mago atrapalhados, com silhueta de brinquedo, dividem o controle físico de **uma única vassoura** — cada assento comanda um eixo do voo — para invadir ilhas flutuantes, registrar magias em um grimório físico e pagar a cota crescente da Guilda antes que a Tempestade Arcana engula tudo.

### 1.2 Elevator Pitch

Para alcançar ilhas cada vez mais valiosas, os jogadores pilotam juntos a mesma vassoura gambiarra, onde o peso da carga desequilibra o voo e um erro de coordenação vira tombo coletivo — com chapéus e barbas voando. Nas ilhas, um supermercado de bairro destruído pelo apocalipse esconde feitiços, loot frágil e ameaças que vão do pombo ladrão de chapéu ao manequim que só se mexe quando ninguém olha. Tudo que importa existe fisicamente no mundo e nas mãos dos personagens.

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
- **Peso importa:** carga pesada de um lado entorta a vassoura e balança o cesto visivelmente.
- **Troca de assento em voo:** permitida, com encaixe magnético no assento. Fora do assento, o jogador sofre a inércia — e pode segurar carga escorregando ou empurrar colega.
- **Queda recuperável:** quem cai abre o **chapéu-paraquedas** (queda lenta por 6s), pode agarrar a corda do guincho e ser içado, ou reaparece na vassoura após 8s ao custo de **60 moedas** (descontadas da apuração se o grupo não tiver saldo) e do item que segurava, que cai no mundo com −20% de integridade e continua recuperável. Ser içado pelo guincho não custa nada: o preço é do teleporte, não da queda — resgatar o amigo é sempre a opção barata.
- **Âncora automática** ao pousar. Eventos e inimigos podem quebrá-la; esquecer botão, não.
- **Guincho de corda falsa:** gancho disparável com linha visual e constraint de mola. Pesca baús de balão, reboca itens superpesados e prende a vassoura em pouso de emergência. Sem cadeia de corpos simulados.

**Divisão de controles por tamanho de grupo:**

| Grupo | Assento 1 | Assento 2 | Assento 3 | Assento 4 |
| --- | --- | --- | --- | --- |
| **2** | Direção (yaw/roll) + **Turbo** | Altitude + **Guincho** | — | — |
| **3** | Direção + **Turbo** | Altitude + **Freio/Âncora** | Operador tático: **Guincho + Escudo** frontal | — |
| **4** | Direção + **Buzina Arcana** (espanta pombos, distrai o Fiscal) | Propulsão/Turbo + **Freio** | Altitude + **Escudo** | Operador tático: **Guincho + Isca** arremessável e suporte do Grimório |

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
- **Transcrição:** segurar o Grimório perto da fonte mágica por 3s. A canalização faz luz e som e atrai inimigos próximos. **Magia repetida conta:** transcrever uma magia já presente no livro adiciona 1 carga e uma nova entrada de sinergia do mesmo tema, com valor de venda decrescente por cópia (1ª 100%, 2ª 60%, 3ª em diante 40%) — é assim que Edição Pura (3+ do mesmo tema) é alcançável com 2 magias por tema, sem incentivar farm do mesmo altar. **Cada altar só pode ser transcrito uma vez por noite** — depois da transcrição ele apaga visualmente; cópias da mesma magia vêm de outros altares da ilha. Sem essa trava, clicar 3 vezes no mesmo pedestal renderia 200% × 1,35 de sinergia sem explorar nada.
- **Uso vs. venda:** magia gravada libera cargas naquela noite e soma valor e tag temática ao livro.
- **Página arrancada:** na apuração, o grupo pode guardar **1 magia** do Grimório em vez de vendê-la — a entrada sai do livro **antes** do cálculo de sinergia, então arrancar a página pode quebrar o combo. A página vira desbloqueio permanente com 1 carga por noite; a biblioteca guarda todas as páginas já arrancadas, mas só **2 podem ser equipadas por noite** (escolhidas na Ilha-Base). Página repetida de magia já guardada vira +1 carga permanente daquela página, até o teto de 2. É a progressão de longo prazo e a decisão difícil da noite — e o teto de equipadas impede que, com 4 magias no catálogo, a decisão se esvazie no Ciclo 2.
- **Perda recuperável:** Grimório que cai no abismo flutua com balão e farol por **60s** para resgate (guincho, magia ou mergulho de paraquedas). Só depois disso se perde naquela noite — o grupo ainda lucra com itens físicos.
- **Sinergia de venda (MVP, 2 temas em jogo):**

| Combo | Condição | Multiplicador |
| --- | --- | --- |
| Tomo Comum | Sem padrão | 1,0x |
| Edição Pura | 3+ magias do mesmo tema | 1,35x |
| Fusão Anômala | 2+ magias de cada um de dois temas | 1,50x |
| Grimório Caótico | 4+ temas distintos | 1,85x (pós-MVP, quando houver 4 temas) |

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

---

## 4. Mundo: Ilha-Base, Ilha do MVP e Travessia

### 4.1 Ilha-Base (Lobby)

Cena fixa em fim de tarde acolhedor, playground físico entre noites: cais de decolagem (praticar voo e guincho), Terminal da Guilda + Balança Arcana (tela diegética 3D visível a todos), Mapa Estelar (3 rotas com modificadores), Espelho (chapéu/barba) e mini-arena de testes com abismo seguro.

### 4.2 Bioma do MVP: Supermercado de Bairro × Pós-Apocalíptico

Corredores de prateleiras gorduchas tombadas, poças ácidas estilizadas, teto rasgado, carrinhos enferrujados como pontes, câmara fria escura (a zona de terror), estoque, caixas registradoras e doca de carga. Uma gramática visual só, bem executada, vale mais que cinco biomas medianos.

**Geração semi-procedural por seed:** 10 módulos `.tscn` (pouso no estacionamento, entrada, 3 variantes de corredor, câmara fria, estoque, arena dos caixas, escritório do gerente/cofre, doca) encaixados por grafo de conectores (`Marker3D`), com validação de conectividade por BFS a partir do pouso e pelo menos 1 cofre/altar em extremidade. Sockets de prop/armadilha/loot/puzzle preenchidos pela seed. Mesma seed = mesma ilha em todos os clientes (só o inteiro viaja pela rede).

**Variedade sem bioma novo — modificadores de rota** (o Mapa Estelar sorteia 1–2 por noite): Apagão (só lanternas e torradeiras), Bandos de Pombos, Fiscal em patrulha reforçada, Loot Frágil Valioso (+50% valor, −50% integridade), Ventania (rajadas na travessia e nas bordas), Câmara Fria Aberta (mais loot, Manequins ativos).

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

### 6.2 Cota calibrada

`Cota(ciclo) = 1.100 × 1,45^(ciclo−1)`, arredondada:

| Ciclo | Cota (3 noites) | Por noite | Leitura |
| --- | --- | --- | --- |
| 1 | 1.100 | 367 | Mediana esperada ~1.330: paga com folga curta e sobra ~230 — a Vassoura Reforçada (500) é meta de stretch do fim do Ciclo 1/início do 2, não brinde. Meta: 65–75% dos grupos pagando |
| 2 | 1.600 | 533 | Rotas Tier 2 pagam ~25% a mais; exige sinergia e modificador bem escolhido |
| 3 | 2.300 | 767 | Exige tier 2/3, página arrancada bem escolhida e pouca queda cara |
| 4+ | 3.350+ | 1.117+ | Replayability e recorde do grupo; receita sobe com tiers de ilha |

A pressão da Noite 3 vem de duas fontes somadas: fechar a cota **e** juntar para o upgrade. Se o grupo já bateu a cota na Noite 2, a Noite 3 continua valendo pela vassoura e pela página arrancada. A receita por noite sobe com tier de rota (magias e loot mais valiosos, risco maior). **Estes números são hipótese de playtest, não verdade:** o M3 mede receita real por noite (separando Noite 1 de grupo novo) e recalibra antes de qualquer conteúdo novo.

### 6.3 Customização

MVP: **chapéu** (pontudo gigante, cone de trânsito, chapéu de chef, balde furado, cartola) e **barba** (clássica volumosa, bigode postiço enorme, trançada curta) — os slots que voam, são roubados e aparecem no clipe. Comprados com excedente ou desbloqueados por conquistas engraçadas ("Perder o Grimório na primeira noite"). Cor de destaque por jogador (azul/vermelho/amarelo/verde) no poncho curto. Pós-MVP: óculos, tronco, pés com som de passo. Sem mantos longos nem simulação de tecido, nunca.

---

## 7. Direção de Arte e Áudio (resumo operacional)

- **Silhuetas gordinhas e legíveis**, bordas chanfradas, smooth shading. Mago "feijão atarracado": 2–2,5 cabeças de altura, braços curtos, mãos de luva, rosto mínimo (olhos-ponto, boca "o"). Um esqueleto base de 15–18 ossos para os 4 jogadores; chapéu/barba em `BoneAttachment3D` que soltam como RigidBody.
- **Materiais foscos:** `StandardMaterial3D` com roughness 0,70–0,92, metallic ~0 (só fivelas/guincho). Color Palette Atlas para props; triplanar com ruído sutil para cenário grande. Sem textura fotográfica, sem UV complexo.
- **Luz:** `WorldEnvironment` com tonemap **AgX**, `DirectionalLight3D` quente `#FFF1D6`, céu procedural para preenchimento, SSAO de raio curto, fog suave separando ilhas, glow contido (farol, magia, neon). Preset baixo desliga SSAO/fog volumétrica — Forward+ precisa rodar a 60 fps em PC médio (alvo: GTX 1060 a 1080p).
- **UI mínima:** nome sobre a cabeça (`Label3D`), retículo discreto, barras limpas, ícones de atalho. Loja/mapa/cota em terminais 3D.
- **Áudio espacial 3D** com reverberação por módulo; sons táteis exagerados para tombo, mola, chapéu caindo e item quebrando; na câmara fria a trilha some e sobra zumbido elétrico e respiração.
- **VoIP por proximidade** com atenuação por distância e corte ao cair no abismo; push-to-talk, mute e volume por jogador. **Acessibilidade:** roda de pings/emotes e legendas de sons importantes, porque jogo dependente de voz exclui quem não pode/não quer falar.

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
| **M1 — Rede + voz (~2–4 sem)** | `NetworkManager` (ENet LAN → Steam P2P), lobby host/join, 4 magos sincronizados, assentos, guincho de mola, 1 objeto compartilhado, **spike de VoIP por proximidade** | 4 instâncias em redes diferentes voam juntas sem jitter grave e se ouvem por proximidade. Se VoIP falhar: corta mecânicas de voz e assume Discord |
| **M2 — Loop completo (~3–4 sem)** | Ilha-Base, 1 ilha fixa montada à mão, Grimório + Contrato diegéticos, 3 magias (Empurrão, Swap, Levitação), itens frágeis + sucata comum (15–45), cota de 3 noites, página arrancada | Grupo sai, voa, grava magia, volta, vende, guarda página, compra upgrade e entra no Ciclo 2 sem ajuda do desenvolvedor |
| **M3 — Variedade e economia (~3–5 sem)** | Geração por seed com 10 módulos, modificadores de rota, Ímã Caótico, Pombo + Fiscal + Manequim, 3 armadilhas, customização chapéu/barba, medição de receita/noite e recalibração da cota | Mesma seed = mesma ilha em todos; sessão de 30 min gera comédia orgânica e 1 susto; Ciclo 1 pago por 65–75% dos grupos testados |
| **M4 — Demo pública** | Arte final toy nos módulos do MVP, página Steam, demo para festival, playtest fechado com 50 grupos, balanceamento | Demo jogável remotamente por estranhos, 60 fps em PC médio, sem crash crítico; wishlist/clipe medidos antes de decidir Early Access |

**Métricas de playtest em todo marco:** tempo até a primeira risada, quedas por noite, taxa de conclusão da raid, sucesso na cota do Ciclo 1, duração da sessão e "vocês jogariam de novo amanhã?" (sim/não sem meio-termo).

### 9.1 Riscos principais

| Risco | Mitigação |
| --- | --- |
| Física da vassoura borrachuda/jitter em rede | Host simula, cliente interpola, passageiro preso ao assento; M1 é gate antes de conteúdo |
| Controle dividido frustra em vez de divertir | Auto-estabilização, queda recuperável, gate M0 com pivô previsto |
| VoIP inviável no prazo | Spike no M1; plano B é cortar mecânica de voz, não atrasar o jogo |
| Procedural repetitivo ou quebrado | 10 módulos bons + modificadores > 40 módulos medianos; BFS + seed determinística |
| Gênero saturado, descoberta difícil | Demo em festival, clipe da vassoura como marketing, 4-pack, preço de impulso |
| IA gera código incompatível entre sessões | GDD + árvore de pastas como contexto fixo, tipagem estática, módulo por prompt |

---

## 10. Fora do MVP (pós-demo, nesta ordem)

1. Segundo bioma (Castelo Medieval × Cyberpunk) e combo Grimório Caótico.
2. Magias restantes e inimigos Bibliotecária/Mímico.
3. Customização completa (óculos, tronco, pés).
4. Ragdoll completo opcional e modo FPS, se rede e performance permitirem — nessa ordem, e só com o rig de 3ª pessoa provado.
5. Modo solo com companheiros de IA — só se a demo provar demanda; não é promessa de lançamento.
