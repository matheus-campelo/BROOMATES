# BROOMMATES (*Tomo & Tombo*)

Jogo co-op de ação, exploração e física cômica com horror leve (**2 a 4 jogadores**, terceira pessoa, **Stylized Toy PBR**), onde aprendizes de mago dividem o controle físico de uma única vassoura para invadir ilhas flutuantes, transcrever magias em um Grimório físico e pagar a cota crescente da Guilda.

> Documento-mestre travado: [`docs/GDD.md`](docs/GDD.md) (v3.2)  
> Regras obrigatórias para IA e contribuidores: [`AGENTS.md`](AGENTS.md) · Contratos técnicos: [`docs/CONTRACTS.md`](docs/CONTRACTS.md) · Backlog: [`docs/PROGRESS.md`](docs/PROGRESS.md) · Dependências: [`docs/DEPENDENCIES.md`](docs/DEPENDENCIES.md) · Pós-MVP: [`docs/BACKLOG_POS_MVP.md`](docs/BACKLOG_POS_MVP.md)
>
> **Objetivo (22/12/2026):** jogo pronto para testar com os amigos no fim do **M3** + **gate de diversão**; o **M4 é fase comercial condicionada** a esse gate, sem compromisso de data. **VoIP espacial por proximidade é inegociável** (GDD v3.2 §0.2): se uma implementação falhar, troca-se a implementação — nunca se assume Discord nem se corta o recurso.

## Requisitos

- **Godot 4.7.2-stable** — versão exata pinada (renderer **Forward+**); não salvar o projeto com outra versão
- **GDScript estritamente tipado** (avisos de tipagem configurados em `project.godot`)
- Alvo de performance: PC (Windows/Linux via Steam), 60 fps em 1080p (referência: GTX 1060; preset baixo desliga SSAO e fog volumétrica)

## Arquitetura de Pastas

```text
res://
├── .github/                  # Templates de PR e automações do repositório
├── docs/                     # Documentação travada (GDD.md)
├── autoload/                 # Singletons globais (game, network, economy, noise, audio, save)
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
│   └── voice/                # Voz por proximidade: microfone, quem fala e ajustes
├── assets/
│   ├── environments/         # WorldEnvironment dos climas quente e frio (AgX, SSAO)
│   ├── materials/            # Palette atlas, materiais foscos, triplanar e especiais
│   ├── models/               # Modelos GLB Stylized Toy PBR
│   └── audio/                # SFX e ambientes 3D
└── tools/                    # Scripts de desenvolvimento e a build para os amigos (build/)
```

## Roadmap e Gates Go/No-Go

Estimativa operacional reestimada (Onda 1 Nota 10, 23/12/2026): **M1 = 4–7 semanas** (não 2–4: rede física host-autoridade + VoIP inegociável + Steam relay/app id/build são o risco central, com spike Steam/VoIP **cedo**, no M1.0). Aritmética honesta: M0 (~1) + M1 (4–7) + M2 (3–4) + M3 (3–5) = **11–17 semanas até o gate de diversão**; o M4 fica **à parte** e condicionado. A estimativa "9–14 semanas até demo" do GDD §9 está superada por esta reestimativa operacional até o GDD ser atualizado por decisão registrada — não usar o número antigo para prometer data.

Critérios mensuráveis completos, limiares, tamanho de amostra e ação de no-go de cada gate: [`docs/progress/gates.md`](docs/progress/gates.md) (fonte única; a tabela abaixo é resumo). Os gates M1 e M2 rodam depois do M3, junto do gate de diversão: a construção não espera por eles.

| Marco | Escopo | Gate de Aceitação (resumo mensurável) |
| --- | --- | --- |
| **M0 — Vassoura divertida?** *(offline, ~1 sem)* | Greybox toy (AgX/SSAO/luz quente), mago em 3ª pessoa, agarrar/arremessar, tombo soltando chapéu/barba, vassoura com 2 controles locais e auto-estabilização | ≥2 duplas novas, explicação ≤60s cronometrada, circuito completo (embarcar → anéis → pousar/ancorar) em ≤5 min por dupla, 0 intervenções do dev; reprovar = pivotar controle antes do M1 |
| **M1 — Rede + voz** *(4–7 sem; spike Steam/VoIP no M1.0, build com dono no M1.8, app id depois do teste com amigos)* | Spike Steam/VoIP cedo, `NetworkManager` (ENet LAN → Steam P2P), lobby host/join + convite Steam, 4 magos sincronizados, assentos, guincho de mola, 1 objeto compartilhado, VoIP por proximidade em produção | 4 instâncias em ≥2 redes/NAT reais, sessão de 20 min sem desconexão/crash, limiares de RTT/jitter/VoIP do `PROGRESS.md` cumpridos e VoIP espacial funcionando — critério do gate, não opcional; reprovar VoIP = trocar a implementação dentro do orçamento do M1, nunca assumir Discord |
| **M2 — Loop completo** *(~3–4 sem)* | Ilha-Base, 1 ilha fixa manual, Grimório e Contrato diegéticos, 3 magias (Empurrão, Swap, Levitação), itens frágeis + sucata comum (15–45), cota de 3 noites e página arrancada | ≥2 grupos novos completam o ciclo (sair → gravar magia → voltar → vender → guardar página → comprar upgrade → Ciclo 2) com 0 ajudas do dev e 0 bloqueios; ajuda e tempo registrados |
| **M3 — Variedade e economia** *(~3–5 sem)* | Geração por seed com 10 módulos, modificadores de rota, Ímã Caótico, Pombo + Fiscal + Manequim, 3 armadilhas, customização chapéu/barba, medição e recalibração da economia | Mesma seed = mesma ilha em todos (100 seeds headless); sessão de 30 min; Ciclo 1 pago por 65–75% **só é declarado com n ≥ 20 grupos** (abaixo disso, reportar contagem, não percentual) |
| **Gate de diversão** *(marco principal)* | Playtest do jogo completo com amigos, build distribuível do M1.8 reaproveitada | ≥3 grupos de amigos sem ajuda do dev; ≥2/3 pedem/jogam 2ª sessão em até 7 dias; "jogaria de novo amanhã?" ≥75% sim. Só então abre o M4 |
| **M4 — Fase comercial** *(condicionada ao gate de diversão)* | Arte final toy nos módulos do MVP, página Steam, demo para festival, playtest fechado com 50 grupos e balanceamento | 50 grupos remotos, ≥95% das sessões sem crash crítico, ≥60 fps (p95 ≤16,6 ms) em 1080p preset médio na GPU alvo declarada; wishlist/clipe avaliados antes de Early Access. Calendário de festivais é referência condicional, não compromisso |

## Build para os amigos

`tools/build/build.sh`, num clone limpo em Linux (com `git-lfs`, `curl`, `unzip`, `zip` e `fontconfig`), deixa em `builds/` um zip para Windows e um para Linux.
Número de versão e envio: [`docs/contracts/11-export.md`](docs/contracts/11-export.md).
Roteiro do teste: [`docs/TESTE_COM_AMIGOS.md`](docs/TESTE_COM_AMIGOS.md).

## Merge e Git LFS (receita resumida)

Detalhe normativo em [`docs/contracts/13-merge-and-lfs.md`](docs/contracts/13-merge-and-lfs.md). Resumo: 1 módulo = 1 branch = 1 PR; binários (`png/glb/gltf/wav/ogg`) só via Git LFS (`.gitattributes`, que nomeia as exceções), com `git lfs pull` antes de abrir o projeto e conferência de que o arquivo no remoto é objeto LFS, não ponteiro vazio nem binário comum; PR só mergeia com CI verde no remoto, item marked `[x]` in its section file under `docs/progress/` in that PR, and, for an asset, a provenance and license line in `docs/DEPENDENCIES.md`. `[x]` in that section file means **merged to main**; trabalho integrado só numa cópia local é registrado como tal, nunca como concluído na main. Não mergear PR de modelo/arte antes de o binário estar na branch via LFS e um clone limpo importar sem erro.

## Convenção de Branches e Commits

- `m0/<modulo>` — tarefas do Marco 0 (ex.: `m0/broom-controller`)
- `m1/<modulo>` — tarefas do Marco 1 (ex.: `m1/network-manager`)
- `chore/<tarefa>` — setup, documentação, higiene e tooling
- `fix/<bug>` — correções pontuais de bugs

Commits seguem padrão semântico (`chore:`, `docs:`, `feat:`, `fix:`). Todo PR deve seguir o checklist em [`.github/PULL_REQUEST_TEMPLATE.md`](.github/PULL_REQUEST_TEMPLATE.md).