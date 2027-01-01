# AGENTS.md — Regras Obrigatórias para Agentes de IA (BROOMMATES)

Este arquivo define as instruções fixas para qualquer agente de IA ou contribuidor que trabalhe neste repositório.
A fonte única e travada da verdade de design e arquitetura é [`docs/GDD.md`](docs/GDD.md) (**GDD v3.2**; a v3.1 FINAL TRAVADA vive só no histórico do Git). Em caso de dúvida ou conflito, `docs/GDD.md` prevalece — **nunca** crie documento de emenda/override paralelo (split-brain para agentes). Não invente sistemas fora do escopo travado. Catálogo pós-MVP em `docs/BACKLOG_POS_MVP.md` não é escopo do MVP.

---

## 1. Engine e Padrões de Código

- **Engine:** Godot **4.7.2-stable** (versão exata pinada em `docs/DEPENDENCIES.md`; não abrir/salvar o projeto com outra versão) com renderer **Forward+**.
- **Linguagem:** GDScript **100% estritamente tipado** — declare tipos explícitos em todas as variáveis, parâmetros, retornos de função e coleções (`Array[T]`, etc.). Os avisos de tipagem em `project.godot` não devem ser relaxados nem silenciados (`untyped_declaration=2`).
- **Tamanho e Modularidade:** Scripts curtos (**100–250 linhas**) e responsabilidade única. Se um script crescer além disso, quebre em componentes menores.
- **Comunicação Desacoplada:** Comunique módulos via `signal` (nunca crie acoplamento rígido direto em árvores profundas sem necessidade).
- **Orientação a Dados:** Armazene dados configuráveis em `Resource` (`.tres`) dentro de `data/`: `SpellData`, `ItemData`, `BroomData`, `CosmeticData`, `RouteModifierData`.
- **Indentação:** Siga `.editorconfig` — `tab` para `*.gd`, 2 espaços para `*.md`, `*.yml`, `*.json`, encoding UTF-8 e fim de linha `LF`.
- **Imports do Godot:** Nunca ignore nem apague arquivos `*.import` nem `*.uid` (ambos versionados).

---

## 2. Contrato de Cena e Fluxo de Trabalho

- **Declare a árvore antes de codar:** Antes de escrever código para qualquer cena ou sistema, declare explicitamente a árvore exata de nós (`Node`, tipos e nomes) e os sinais/interfaces envolvidos.
- **Escopo por tarefa:** Trabalhe em **um único módulo por PR/sessão**. Não misture refatorações não relacionadas ou múltiplos sistemas no mesmo commit/PR.
- **Estrutura de pastas fixa:** Respeite estritamente a árvore de diretórios definida na Seção 8 de `docs/GDD.md` (`autoload/`, `data/`, `scenes/`, `assets/`).
- **Greybox com visual alvo:** O greybox já deve usar o `WorldEnvironment` final (AgX, SSAO, luz quente `#FFF1D6`) desde o M0 para validar leitura visual cedo.
- **Sem autoloads prematuros:** Só registre singletons em `project.godot` (`[autoload]`) quando o respectivo script já existir e estiver validado.
- **Contratos técnicos vivos:** Antes de implementar colisões, inputs, grupos, schemas `.tres` ou sinais globais, consulte [`docs/CONTRACTS.md`](docs/CONTRACTS.md) (rede/RPC §7, save §8, addons §9, assets §10, export §11). Edit the section file under `docs/contracts/` in the same PR. `docs/CONTRACTS.md` is only the index. Input e layer names vivem também no `project.godot` e mudam juntos.
- **Gamepad com paridade:** toda ação nova precisa de binding de teclado/mouse **e** gamepad (`docs/CONTRACTS.md` §2.3).
- **Dependências:** nenhum addon ou asset de terceiros entra sem registro em [`docs/DEPENDENCIES.md`](docs/DEPENDENCIES.md) no mesmo PR.
- **Rastreador de progresso:** Siga a fila de módulos em [`docs/PROGRESS.md`](docs/PROGRESS.md). Each section is a file under `docs/progress/`; the old path is the index. Crie a branch indicada e marque o módulo concluído (`[x]`) in that section file, no próprio PR. Todo PR deve passar no CI headless (`.github/workflows/ci.yml`).
- **Suites:** there is no central list to edit. Each suite file carries `# green:` and `# seconds:`. `tests/run_suites.sh` finds the suites and fails if a suite file has no green line.
- **What runs where:** on your computer, run only the suites that cover the change, once, at its final version: `tools/check.sh suites <suite.gd>...`, all of them in one call. Repeat a suite only when its result depends on timing. The whole set runs on GitHub for every pull request: never run it locally.
- **One way to run each check:** `tools/check.sh` runs the suites, the script check, the pictures, the draw call gate and the import. It reuses an import that is still valid and asks a shared computer's line for what the run was measured to need: call it as it is, never inside another ask, and never start Godot for a check by hand. Take every picture of a change in one call, which is one game start.

---

## 3. Travas de Escopo do MVP (O QUE NÃO FAZER)

- **Perspectiva 100% terceira pessoa:** **NUNCA** implemente modo FPS no MVP. Use apenas um rig de câmera em terceira pessoa sobre o ombro (com aproximação diegética ao erguer Grimório ou Contrato).
- **1 bioma único:** **Supermercado de Bairro × Pós-Apocalíptico**. Não crie outros biomas no MVP; variedade vem de **modificadores de rota** (`RouteModifierData`).
- **Sem active ragdoll:** Não implemente ragdoll físico completo no MVP. Use apenas **tombo animado (1,2–2,0s)** + **chapéu e barba** desprendíveis como `RigidBody3D` (`detached_prop.tscn`).
- **Guincho de corda falsa:** Implemente o guincho com **linha visual + força de mola (spring constraint)**. **NUNCA** simule cadeia física segmentada em rede.
- **Conteúdo travado (não adicionar extras):**
  - **4 magias:** Empurrão Telecinético, Troca de Lugar (Swap), Levitação Instável, Ímã Caótico.
  - **3 inimigos + 1 evento:** Pombo Mutante Gigante, Fiscal da Guilda Sombria (com **percepção auditiva formal** via sistema de ruído), Manequim de Vitrine (congela apenas por **LOS via raycast da cabeça do mago** + cone de encarada — **NUNCA** pelo frustum da câmera) + Sombra de Fenda (evento de fim de tempo).
  - **3 armadilhas:** Ventilador industrial cíclico, Mina de mola cômica, Esteira rolante acelerada.
  - **10 módulos de ilha:** apenas as 10 cenas `.tscn` do supermercado definidas no GDD.
  - **Customização:** apenas **chapéu** e **barba** (slots que voam no tombo e podem ser roubados pelo Pombo). Sem mantos longos nem simulação de tecido.
- **Design de UX e Controles:**
  - **Não embaralhar controles** do jogador.
  - **Âncora automática** ao pousar (eventos/inimigos podem quebrá-la; esquecer botão, não).
  - **Sem menus em tela cheia durante a ação:** Grimório, Contrato e terminais da Ilha-Base são diegéticos.
  - **Assentos escalam com o grupo (2–4):** upgrades de vassoura mudam performance e cesto, nunca quem pode jogar.

---

## 4. Arquitetura de Rede e Geração

- **Host-autoridade:** Clientes enviam input; o host simula vassoura, guincho (mola), Grimório, itens, acessórios soltos, inimigos e economia. Predição local apenas no movimento do próprio personagem; vassoura e objetos usam interpolação nos clientes. Passageiros travam na transformação local do assento.
- **Seed determinística:** Apenas o inteiro `seed` trafega pela rede. Cada cliente gera a mesma ilha com os 10 módulos via grafo de conectores (`Marker3D`). Conectividade **obrigatoriamente validada por BFS** antes do spawn (seed inválida incrementa automaticamente).
- **Transporte:** **ENet** encapsulado em `NetworkManager` para desenvolvimento LAN. **Steam P2P/relay é obrigatório antes de qualquer playtest externo** (NAT). Sem servidor dedicado.
- **VoIP espacial por proximidade — inegociável:** Entra no M1 (spike M1.5). O spike M1.0 escolheu o two-voip (`docs/DEPENDENCIES.md`). Se a implementação falhar, troca-se a implementação — **nunca** assumir Discord nem cortar o recurso. Inimigo dependente de microfone pode ser cortado; o VoIP, não.

---

## 5. Direção de Arte e Performance

- **Estilo:** Stylized Toy PBR — silhuetas gordinhas e legíveis, bordas chanfradas, smooth shading, sem texturas fotográficas ou UVs complexos.
- **Materiais:** `StandardMaterial3D` foscos (valores duros em `docs/CONTRACTS.md` §10; metais só em fivelas/guincho). Use palette atlas para props e triplanar com ruído sutil para cenários grandes.
- **Iluminação:** `WorldEnvironment` com tonemap **AgX**, `DirectionalLight3D` quente **`#FFF1D6`**, SSAO de raio curto, fog suave e glow contido.
- **Performance:** Preset gráfico baixo deve **desligar SSAO e fog volumétrica**. Meta: **60 fps** em PC médio (referência: GTX 1060 a 1080p).
- **Bíblia visual e produção:** Siga [`docs/ART_DIRECTION.md`](docs/ART_DIRECTION.md) (sem *toon outline* preto global, orçamentos duros em `docs/CONTRACTS.md` §10–§11, sockets de osso fixos; arte/SFX por IA ou modelos gratuitos modificados por IA, com divulgação no Steam, licença comercial registrada em `docs/DEPENDENCIES.md` e sem imitar IP de terceiros — GDD §0.2 item 9).
