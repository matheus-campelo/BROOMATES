# CLAUDE.md — Ponteiro de Instruções (BROOMMATES)

Antes de qualquer alteração neste repositório, leia e siga estritamente:

1. [`AGENTS.md`](AGENTS.md) — regras obrigatórias para agentes de IA.
2. [`docs/GDD.md`](docs/GDD.md) — fonte única e travada de design e arquitetura (**GDD v3.2**; v3.1 preservada no histórico do Git). Em caso de conflito, `docs/GDD.md` prevalece.
3. [`docs/CONTRACTS.md`](docs/CONTRACTS.md) — Collision Layers, Input Map, Node Groups, schemas de `Resource` e sinais canônicos.
4. [`docs/PROGRESS.md`](docs/PROGRESS.md) — fila de módulos (1 módulo = 1 PR) e status atual do projeto.
5. [`docs/ART_DIRECTION.md`](docs/ART_DIRECTION.md) — direção visual *Stylized Toy PBR*, paleta, climas de luz, VFX e checklist Blender → `.glb`.

## Invariantes Rápidos

- **Engine:** Godot **4.7.2-stable** (pinado, ver `docs/DEPENDENCIES.md`), renderer Forward+, GDScript 100% estritamente tipado (`untyped_declaration=2`). Input/layers já codificados no `project.godot` (teclado/mouse/gamepad); contratos de rede/save/addons/assets/export em `docs/CONTRACTS.md` §7–§11.
- **Escopo/Fluxo:** Declare a árvore de nós antes de codar; scripts curtos (100–250 linhas); comunicação por `signal`; dados em `Resource` (`.tres`); 1 módulo por PR.
- **Travas do MVP:** 100% terceira pessoa (sem FPS), 1 bioma único (Supermercado de Bairro × Pós-Apocalíptico + modificadores de rota), sem active ragdoll (tombo animado + chapéu/barba como `RigidBody3D`), guincho de corda falsa (linha visual + mola).
- **Arte/Performance:** Stylized Toy PBR (roughness 0.70–0.92, AgX, SSAO, luz quente `#FFF1D6`, preset baixo desligando SSAO/fog volumétrica).
