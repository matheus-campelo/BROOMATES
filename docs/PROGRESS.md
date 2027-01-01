# PROGRESSO E BACKLOG DE MÓDULOS — BROOMMATES

Rastreador oficial de implementação módulo a módulo (**1 módulo = 1 branch = 1 PR**).
Referências obrigatórias: [`docs/GDD.md`](GDD.md) (v3.2) · [`docs/CONTRACTS.md`](CONTRACTS.md) · [`docs/ART_DIRECTION.md`](ART_DIRECTION.md) · [`docs/DEPENDENCIES.md`](DEPENDENCIES.md) · [`AGENTS.md`](../AGENTS.md).

> **Instrução para agentes de IA:** Antes de iniciar uma tarefa, verifique qual é o próximo item `[ ]` na sequência do marco atual (no M2, pela regra **Ordem** do M2.0; no M3, pela **Ordem** do M3). Trabalhe apenas naquele módulo, use o nome de branch sugerido, declare a árvore de nós antes de codar, update the section file under `docs/contracts/` if you add a contract, and mark the item `[x]` in its section file in the same PR. Não pule itens nem junte dois itens no mesmo PR: se um item parecer grande demais, propose the split in that section file in a `chore/` PR before building it.
>
> **Definition of Done (todo item):** CI verde · nenhum erro/warning novo no console do Godot 4.7.2-stable · new contracts recorded in the section file under `docs/contracts/` · item marcado `[x]` in its section file · PR descreve como testar manualmente em ≤5 passos.

> **Objetivo e ordem (decisão do Matheus, 22/12/2026):** a ideia é ter um **jogo pronto para testar com os amigos**; se for divertido, ajustamos para tornar comercial. Marco principal = fim do **M3** (jogo jogável completo) + **gate de diversão** no playtest com amigos. O **M4 inteiro é fase comercial condicionada** a esse gate — só entra se o playtest aprovar a diversão. Página Steam, cápsula e calendário Witch Fest → Next Fest **não são compromisso de data**: são decisão posterior ao gate (datas mantidas como referência condicional).
>
> **Testes com pessoas (decisão do tcortega, 23/12/2026):** a construção só espera por gente de fora no fim do M3, com todas as regras prontas. Os GATES M1 e M2 rodam ali, junto do GATE M3 e do gate de diversão, e o GATE M0, ainda aberto, não segura a fila. Antes disso só há as sessões dos protótipos do M2.0.
>
> **Ordem do M4 (decisão do tcortega, 31/12/2026):** os itens M4.1 a M4.9 são construídos **antes** do teste com amigos. Isso substitui, só para a construção, a regra de que o M4 abre depois do gate de diversão. Todo gate continua valendo e nenhum foi cumprido: todas as caixas de gate seguem `[ ]`. Gasto comercial, M4.10, página na Steam e demo pública seguem fechados até o gate de diversão ser aprovado. A ordem das 20 partes e as fatias estão em [`progress/m4.md`](progress/m4.md).
>
> **Cronograma reestimado (Onda 1 Nota 10, 23/12/2026):** **M1 = 4–7 semanas** (spike Steam/VoIP cedo no M1.0, app id depois do teste com amigos, build distribuível com dono no M1.8). Total honesto até o gate de diversão: M0 (~1) + M1 (4–7) + M2 (3–4) + M3 (3–5) = **11–17 semanas**, M4 à parte. A estimativa "9–14 semanas até demo pública" do GDD §9 está superada operacionalmente (ela nem incluía o M4 na soma) até o GDD ser atualizado por decisão registrada; nenhum agente promete data a partir do número antigo.
>
> **Verdade deste arquivo:** `[x]` = **mergeado na main com CI verde no remoto** (receita em `docs/CONTRACTS.md` §13). Item pronto só numa cópia local/integrada fica `[ ]` com anotação "(local, PR #N aberto)". Em 24/12/2026: M0.3/M0.4/M0.5 estão mergeados e o GLB do mago está na main (PR #20); a main tem CI verde desde o PR #21.

Each section is its own file, so a change edits that section and not this index. Mark a finished module in its section file. Add a line here only when a section is added.

- [Estado dos testes e do CI (Onda 2 — limpeza, 23/12/2026)](progress/ci.md)
- [Gates mensuráveis (fonte única de limiares)](progress/gates.md)
- [Critérios nota-10 por ponto](progress/nota-10.md)
- [Mapa GDD → item (sistemas sem dono, mapeados na Onda 1)](progress/gdd-map.md)
- [Setup Inicial](progress/setup.md)
- [M0 — Vassoura divertida? *(offline, greybox)*](progress/m0.md)
- [M1 — Rede + voz *(reestimado: 4–7 semanas; spike cedo, build com dono)*](progress/m1.md)
- [M2 — Loop completo](progress/m2.md)
- [M3 — Variedade e economia](progress/m3.md)
- [M4 — Fase comercial *(construção antes do teste com amigos, por decisão de 31/12/2026; gates seguem abertos; M4.10 e gasto comercial só após o gate de diversão)*](progress/m4.md)
