# BACKLOG PÓS-MVP — BROOMMATES

Catálogo de candidatos **fora do MVP**, filtrado do relatório externo de
mercado/design (dez/2026) e da v3.1. Nada daqui entra no MVP (4 magias,
3 inimigos + evento, 3 armadilhas, 10 módulos, 1 bioma) sem PR `chore/`
reabrindo escopo e atualizando `docs/GDD.md`. Valores são ponto de partida
para `.tres`, não balanceamento fechado.

**Travas de promoção (Onda 1 Nota 10):** nenhum item daqui promove antes do
gate de diversão aprovado (`docs/PROGRESS.md`), exceto por decisão registrada
do Matheus; item dependente de microfone/VoIP (Bolha de Silêncio, Bibliotecária)
só promove com o VoIP espacial provado no gate M1 — e **nada** daqui vira plano B
de comunicação: VoIP espacial é inegociável, sem assumir Discord (GDD v3.2 §0.2).
Item com custo de rede alto (ex.: Fenda de Caixa Rápido, Ctrl+Z Arcano) exige
spike com limiares medidos antes do PR de promoção. Já promovidos ao MVP e
**não** duplicar daqui: Expedição Diária (seed no M3.11; placar segue opcional
abaixo), Rádio Fenda FM/post-its e carimbos (camada diegética M2.6/M3.11),
Modo Guindaste/Buzina Arcana (M1.4), Treino Livre solo (M2.3), ping/emotes
(M2.13). Se o cronograma apertar, vale a lista de corte do `docs/PROGRESS.md`
antes de promover qualquer candidato novo.

## Magias candidatas (SpellData — expansão/Early Access)

Expandir para 3+ magias por tema também resolve organicamente a variedade
de Edição Pura. Prioridade herdada da v3.1: Mola Etérea, Piso Sabão, Clone
Inflável, Vínculo Arcano, Polimorfia, Glitch de Fase, Choque Estático
(Bolha de Silêncio só com VoIP sólido). Novas do relatório:

| Magia | Tema | Ajuda | Caos / sabotagem | Sinergia |
| --- | --- | --- | --- | --- |
| Âncora de Chumbo | Pós-Apocalíptico | Massa ×5 por 5s num alvo | Passageiro pesado faz o bico da vassoura mergulhar; sobre abismo, queda reta | 1 jogador aciona Gangorra/placas de peso (ideal p/ duplas); derruba o Pombo |
| Cola de Prateleira | Cotidiano | Zona pegajosa 6s ou cola dois corpos por 8s | Cola dois magos ombro a ombro; cola o Grimório na cara do colega | Fixa loot no cesto sob Ventania; imobiliza o Fiscal 4s |
| Eco de Oferta | Cotidiano | Cone sonoro empurra leves + pulso de ruído 25m no impacto | Derruba aliados soltando chapéus/barbas | Atordoa bandos de Pombos; direciona o Fiscal via `noise_system.gd` |
| Bola de Promoção | Cotidiano | Encapsula item pesado/aliado em esfera rolante 5s, sem perda de integridade | Ângulo errado vira boliche rumo ao abismo, com amigo gritando dentro | Acelera item de 2 mãos; derruba o Fiscal como pino |
| Fenda de Caixa Rápido | Pós-Apocalíptico | Dois micro-portais ligados 5s (12m, atravessa parede fina/claraboia) | Fechar no meio cospe o colega sem barba; Fiscal enfia a prancheta pelo portal | Arremessa loot do Estoque direto p/ a vassoura. **Custo de rede alto — só pós-MVP** |
| Ctrl+Z Arcano (Déjà-Vu) | Pós-Apocalíptico | Rebobina objeto/mago à posição e integridade de 3s atrás | Rebobina o colega para onde o Manequim/prensa acabou de chegar | Resgate dramático de item espatifado ou Grimório na borda |

## Itens candidatos (ItemData — uso duplo)

| Item | Valor/porte | Ruído | Função dupla | Risco/comédia |
| --- | --- | --- | --- | --- |
| Fardo de Papel Higiênico Dourado ("Pergaminho Macio Imperial") | 280 · 2 mãos, peso ~nulo | 2m | Airbag portátil: cair sobre ele anula o tombo; não entorta a vassoura | Tapa ~70% da visão do portador (exige guia por voz); −40% em poça ácida |
| TV de Tubo com VHS Amaldiçoada | 350 · superpesado (guincho/2p) | 22m intermitente | Estática luminosa congela o Manequim sem jogador olhando | Propagandas estridentes aleatórias atraem o Fiscal |
| Batedeira Industrial Possuída | 210 · pesado 2 mãos | 16m ligada | Hélice frontal rebate Pombos e empurra carrinhos/caixas | Vibração gira o portador e arranca a barba se ligada >4s |
| Leitor de Código de Barras Arcano ("Varinha de Contabilidade Rubra") | 130 · leve 1 mão | 14m por "BIP!" | Escaneia altares/itens à distância (magia, valor, integridade) | Cada BIP chama o Fiscal; laser vermelho assusta aliados |
| Esfregão Enfeitiçado com Balde | 95 · leve 1 mão | 8m | Limpa poça ácida 12s; "varre" mina de mola sem detonar | Quebrado, cria nuvem de espuma escorregadia p/ todos |
| Pote de Picles de Estase | 50 · leve, muito frágil | 15m ao quebrar | Vende inteiro ou vira granada −50% velocidade 4s (raio 5m) | Impacto >3 m/s estoura na mão e deixa o grupo lento diante do Fiscal |

## Modificadores de rota candidatos (RouteModifierData)

| Modificador | Mecânica | Dinâmica |
| --- | --- | --- |
| Horário de Pico Fantasma | 3–4 carrinhos vazios deslizam sozinhos em rotas fixas, rodinha rangendo | Atropelam distraídos; montáveis como "táxi" arriscado |
| Vazamento dos Congeladores | Névoa densa de 80cm no piso (dissipa com Torradeira/farol); loot da Câmara Fria +30% | Esconde minas, poças e chapéus caídos; força iluminar e comunicar |
| Auditoria de Excesso de Carga | Inclinação por peso na vassoura +60%; itens pesados +40% de adicional | Extração aérea vira equilíbrio dramático entre assentos |

## Inimigos candidatos (pós-MVP, sem depender de reconhecimento de voz)

- **Empilhadeira Autônoma Desgovernada:** patrulha Estoque/Doca com bipe de
  marcha à ré antes de acelerar em linha reta, arremessando loot e
  jogadores; subir nos garfos alcança prateleiras elevadas.
- **Estagiário-Sombra Fotocopiador:** sai da xerox da gerência replicando
  silhueta, chapéu e barba de um jogador (sem voz, barba invertida como
  pista); acompanha em silêncio, fecha portas e tenta trocar o Grimório
  verdadeiro por fotocópia sem valor.
- Herdados da v3.1: Bibliotecária (só com VoIP provado), Mímico de Carrinho.

## Estrutural pós-demo (ordem do GDD §10)

1. Bioma 2: Castelo Medieval × Cyberpunk como **Agência Bancária
   Feudal-Neon** (senhas de guichê, cofres de masmorra, guardas de armadura
   com tasers) + combo Grimório Caótico (1,85x).
2. Customização completa (óculos, tronco, pés com som de passo).
3. Ragdoll completo opcional e modo FPS — nessa ordem, só com o rig de
   3ª pessoa provado.
4. Solo com companheiros de IA — só se a demo provar demanda.
5. Placar online da Expedição Diária (Steam Leaderboards) — a seed diária
   entra no M3.11; o placar é opcional M4/pós-demo.
6. Reavaliar Godot 4.8+ no M3 (pin atual 4.7.2-stable, ver S0.6).
