## Mapa GDD → item (sistemas sem dono, mapeados na Onda 1)

Mapeamento, **não escopo novo**: cada linha é sistema já descrito no GDD que não tinha item explícito. Onde o item é novo (M1.0, M1.8, M2.9–M2.13), ele só fatia o que o GDD já pede; onde já havia item, o "pronto quando" dele foi explicitado.

| Sistema (GDD) | Dono |
| --- | --- |
| Spike Steam/VoIP cedo; decisão netfox × manual; licença GodotSteam | **M1.0** (novo) |
| App id Steam (dono Matheus, depois do teste com amigos) + build distribuível mínimo + canal p/ amigos | **M1.0** (decisão) + **M1.8** (novo) |
| Convite Steam overlay/amigos; identidade estável p/ rejoin; versão incompatível | M1.6 / M1.7 (explicitado) |
| Troca de assento em voo; verbos Escudo (3–4) e Isca (4); Buzina por grupo | M1.3 / M1.4 (explicitado) |
| VoIP produção: atenuação, corte no abismo, PTT, mute, volume por jogador, dispositivo, RMS barba/chapéu | M1.5 (explicitado) |
| Queda: chapéu-paraquedas 6s, respawn 8s, resgate 60/75/90/110, item cai −20%, ping no paraquedas; içar pelo guincho grátis | **M2.9** (novo) |
| Mãos: leve/pesado, carregamento compartilhado 2p, arremesso carregado, ajudar caído (tombo ÷2), estamina/ofegância, escalar borda | M0.2 (base) + **M2.9** (completo em rede) |
| Ilha-Base: Mapa Estelar 3 rotas, Terminal da Guilda, Balança Arcana, Espelho, mini-arena | **M2.10** (novo; hub físico é M2.3) |
| Travessia gameplay: anéis de corrente (impulso), destroços giratórios, baús em balão, rajadas telegrafadas | **M2.11** (novo; arte final M4.5) |
| Itens de uso duplo: 6 funções individuais + piscina de spawn (6–10 itens, 1–3 destaques, média ~35) | **M2.12** (novo; loot base M2.6) |
| Ping wheel/emotes + saudação arcana; legendas de sons críticos e de quem fala (base) | **M2.13** (novo; polimento M4.6/M4.7) |
| Modificadores de rota: 6 efeitos nomeados (Apagão, Bandos, Fiscal reforçado, Loot Frágil, Ventania, Câmara Fria Aberta) | **M3.4a** (todos, menos a Ventania) + **M3.4b** (Ventania) |
| Pombo (ninho/recuperar), Fiscal (apreensão), Manequim (cone 100°/35 m, agarre), Sombra (atrasar com luz) | M3.7 / M3.8 (explicitado) |
| Preços que o GDD não trava: valor base por magia, cosméticos, equipamentos além da vassoura | Decididos em `docs/CONTRACTS.md` §4.3; a telemetria do M3.11 recalibra |
| Receita por tamanho de grupo (hipótese "mais mãos = mais receita") | Telemetria M3.11 separando 2/3/4; até lá é hipótese declarada |
| Settings (volume/preset/sensibilidade) e textos PT-BR→EN | M4.6 / M4.9 (dono explicitado; remapeamento é pós-MVP) |
| Métricas de playtest do GDD §9 | Tabela de gates acima (instrumento de todo gate) |
| **Redesenho pós-playtest 24/12/2026 (proposta, não GDD ainda):** eixos diagonais opostos 2/3/4P + fadiga/assento vazio (emendas E1/E2/E7) | **M2.0a–M2.0c** (protótipo/decisão) + **M2.14** (produção condicional) |
| **Redesenho pós-playtest (proposta):** dano/reparo 4 componentes, itens físicos/um-item, mapa assimétrico, ritmo da travessia, 2º guincho (E3–E6/E8) | **M2.0d–M2.0f** (protótipo/decisão) + **M2.15–M2.18** (produção condicional) |
| **Redesenho pós-playtest (proposta):** voo limitado (Fôlego do Coração) + launch estilingue coletivo (Cabo Envergado), emendas E9/E10 | **M2.0g** (protótipo/decisão) + **M2.19** (produção condicional) |

**Lista de corte (se atrasar, nesta ordem — só itens já opcionais/condicionados; conteúdo travado do MVP só cai por decisão do Matheus com PR `chore/`):** 1) placar Steam da Expedição Diária; 2) M2.7d/e além do mínimo legível (não bloqueia M3); 3) Rádio Fenda FM/post-its além do texto diegético mínimo; 4) cosméticos além de 5 chapéus/3 barbas do GDD §6.3 (não existem no MVP — não criar); 5) calendário de festivais (já condicional). Cortar VoIP, Steam relay ou build para amigos **não** é opção de corte: são pré-requisito dos gates.

---

