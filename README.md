# BROOMMATES (*Tomo & Tombo*)

Jogo co-op de ação, exploração e física cômica com horror leve (**2 a 4 jogadores**, terceira pessoa, **Stylized Toy PBR**), onde aprendizes de mago dividem o controle físico de uma única vassoura para invadir ilhas flutuantes, transcrever magias em um Grimório físico e pagar a cota crescente da Guilda.

> Documento-mestre travado: [`docs/GDD.md`](docs/GDD.md) (v3.1)  
> Regras obrigatórias para IA e contribuidores: [`AGENTS.md`](AGENTS.md) · Contratos técnicos: [`docs/CONTRACTS.md`](docs/CONTRACTS.md) · Backlog: [`docs/PROGRESS.md`](docs/PROGRESS.md) · Dependências: [`docs/DEPENDENCIES.md`](docs/DEPENDENCIES.md)

## Requisitos

- **Godot 4.5.2-stable** — versão exata pinada (renderer **Forward+**); não salvar o projeto com outra versão
- **GDScript estritamente tipado** (avisos de tipagem configurados em `project.godot`)
- Alvo de performance: PC (Windows/Linux via Steam), 60 fps em 1080p (referência: GTX 1060; preset baixo desliga SSAO e fog volumétrica)

## Arquitetura de Pastas

```text
res://
├── .github/                  # Templates de PR e automações do repositório
├── docs/                     # Documentação travada (GDD.md)
├── autoload/                 # Singletons globais (game, network, economy, noise, audio)
├── data/                     # Resources (.tres) orientados a dados
│   ├── spells/               # SpellData (4 magias do MVP)
│   ├── items/                # ItemData (uso duplo + sucata comum)
│   ├── brooms/               # BroomData (upgrades de performance)
│   ├── modifiers/            # RouteModifierData (modificadores de rota)
│   └── cosmetics/            # CosmeticData (chapéu e barba)
├── scenes/
│   ├── main/                 # Menu principal e mundo do jogo
│   ├── player/               # Mago em 3ª pessoa, input e acessórios desprendíveis
│   ├── vehicles/             # Vassoura compartilhada e guincho (mola)
│   ├── objects/              # Grimório, Contrato, loot físico e altar de magia
│   ├── world/
│   │   └── modules/          # Ilha-Base, gerador determinístico e 10 módulos
│   ├── enemies/
│   │   └── variants/         # BaseEnemy, Pombo, Fiscal, Manequim e Sombra de Fenda
│   ├── traps/                # Ventilador, Mina de Mola e Esteira
│   └── voice/                # VoIP por proximidade (spike no M1)
└── assets/
    ├── environments/         # WorldEnvironment (AgX, SSAO, luz quente #FFF1D6)
    ├── materials/            # Palette atlas, materiais foscos e triplanar
    ├── models/               # Modelos GLB Stylized Toy PBR
    └── audio/                # SFX e ambientes 3D
```

## Roadmap e Gates Go/No-Go

| Marco | Escopo | Gate de Aceitação |
| --- | --- | --- |
| **M0 — Vassoura divertida?** *(offline, ~1 sem)* | Greybox toy (AgX/SSAO/luz quente), mago em 3ª pessoa, agarrar/arremessar, tombo soltando chapéu/barba, vassoura com 2 controles locais e auto-estabilização | **Go/no-go:** 2 pessoas pilotam por 5 min sem tutorial longo e riem. Se frustra ou exige >60s de explicação, pivota o esquema de controle antes de seguir |
| **M1 — Rede + voz** *(~2–4 sem)* | `NetworkManager` (ENet LAN → Steam P2P), lobby host/join, 4 magos sincronizados, assentos, guincho de mola, 1 objeto compartilhado, spike de VoIP por proximidade | 4 instâncias em redes diferentes voam juntas sem jitter grave e se ouvem por proximidade. Se VoIP falhar: corta mecânicas de voz e assume Discord |
| **M2 — Loop completo** *(~3–4 sem)* | Ilha-Base, 1 ilha fixa manual, Grimório e Contrato diegéticos, 3 magias (Empurrão, Swap, Levitação), itens frágeis + sucata comum (15–45), cota de 3 noites e página arrancada | Grupo sai, voa, grava magia, volta, vende, guarda página, compra upgrade e entra no Ciclo 2 sem ajuda do desenvolvedor |
| **M3 — Variedade e economia** *(~3–5 sem)* | Geração por seed com 10 módulos, modificadores de rota, Ímã Caótico, Pombo + Fiscal + Manequim, 3 armadilhas, customização chapéu/barba, medição e recalibração da economia | Mesma seed = mesma ilha em todos; sessão de 30 min gera comédia orgânica e 1 susto; Ciclo 1 pago por 65–75% dos grupos testados |
| **M4 — Demo pública** | Arte final toy nos módulos do MVP, página Steam, demo para festival, playtest fechado com 50 grupos e balanceamento | Demo jogável remotamente por estranhos, 60 fps em PC médio, sem crash crítico; métricas de wishlist/clipe avaliadas antes de Early Access |

## Convenção de Branches e Commits

- `m0/<modulo>` — tarefas do Marco 0 (ex.: `m0/broom-controller`)
- `m1/<modulo>` — tarefas do Marco 1 (ex.: `m1/network-manager`)
- `chore/<tarefa>` — setup, documentação, higiene e tooling
- `fix/<bug>` — correções pontuais de bugs

Commits seguem padrão semântico (`chore:`, `docs:`, `feat:`, `fix:`). Todo PR deve seguir o checklist em [`.github/PULL_REQUEST_TEMPLATE.md`](.github/PULL_REQUEST_TEMPLATE.md).