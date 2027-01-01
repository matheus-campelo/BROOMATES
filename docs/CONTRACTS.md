# CONTRATOS TÉCNICOS — BROOMMATES

Este documento trava os contratos de baixo nível do **Godot 4.7.2-stable** (versão pinada, ver `docs/DEPENDENCIES.md`) entre sessões de IA e módulos independentes.  
Fonte superior de design: [`docs/GDD.md`](GDD.md) (**v3.2**; v3.1 preservada no histórico do Git).

> **Maintenance:** Any PR that adds or changes collision layers, input actions, node groups, resource schemas or autoload signals must update that section file under `docs/contracts/` in the same PR. This index changes only when a section is added or removed.

---

Each section is its own file, so a change edits that section and not this index. This page only lists them. The GDD stays the single design source. A contract change updates the section file. Add a line here only when a section is added.

- [1. Collision Layers 3D (Layers 1–16)](contracts/01-collision-layers.md)
- [2. Input Map (`project.godot` `[input]`)](contracts/02-input-map.md)
- [3. Node Groups](contracts/03-node-groups.md)
- [4. Schemas de `Resource` (`data/`)](contracts/04-resource-schemas.md)
- [5. Autoloads e Sinais Canônicos](contracts/05-autoloads.md)
- [6. Protocolo de Testes Automatizados (CI)](contracts/06-automated-tests.md)
- [7. Rede, Autoridade e RPCs](contracts/07-network.md)
- [8. Save e Persistência](contracts/08-save.md)
- [9. Addons e Dependências Externas](contracts/09-addons.md)
- [10. Pipeline de Assets](contracts/10-assets.md)
- [11. Export e Build](contracts/11-export.md)
- [12. Arena Greybox M0 (`GreyboxArena`, M0.4)](contracts/12-greybox-arena.md)
- [13. Merge, Git LFS e Verdade do `PROGRESS.md`](contracts/13-merge-and-lfs.md)
- [14. Text and languages](contracts/14-text.md)
