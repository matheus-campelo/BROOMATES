# TESTE COM AMIGOS

Roteiro do primeiro teste do jogo com contas Steam reais, entre casas diferentes.
Até aqui, tudo o que depende da Steam só foi provado com um substituto dela ([`docs/contracts/07-network.md`](contracts/07-network.md)).
Os números que aprovam ou reprovam os gates M1, M2, M3 e de diversão vivem só em [`docs/progress/gates.md`](progress/gates.md); este roteiro diz como colher cada um.

São duas partes, com a mesma build:

1. **Sessão técnica** ("No dia"): a rede e a voz do gate M1. Quem faz o jogo pode jogar.
2. **Grupos sem desenvolvedor** (mais abaixo): os gates M2, M3 e de diversão, com pelo menos 3 grupos.
   Só começa depois que a sessão técnica passar, para um defeito de rede não estragar a primeira vez de um grupo.

**Quando:** depois do M3, com todas as regras do jogo prontas.
Não espera arte nem som finais: eles são do M4, que só abre se este teste aprovar.
**Quem, na sessão técnica:** 4 pessoas, cada uma com a própria conta Steam, em pelo menos 2 casas (melhor 4).
Uma 5ª pessoa serve só para o passo 9.
Todos precisam ser amigos de quem abre a sala, na Steam.

## Antes do dia

1. [ ] Faça e mande a build pelos passos do "Canal de distribuição", em [`docs/contracts/11-export.md`](contracts/11-export.md).

Ninguém recebe instrução além do `LEIA-ME.txt` que está no zip.
O que precisar ser explicado é falha do jogo: anote.

## O registro do jogo

O jogo escreve cada conexão da Steam no próprio registro, uma linha quando ela abre, outra a cada 10 s e outra se ela acaba:

```text
Steam 20:14:05: Ana (7656119XXXXXXXXXX) pelo relay gru, ping 23 ms, chega 100%
Steam 20:31:40: Ana (7656119XXXXXXXXXX) acabou (1000): ...
```

- `pelo relay` e o código do lugar: a conexão passa pela Valve, como tem de ser. `SEM RELAY` é falha.
- `ping`: ida e volta até a outra pessoa, medida pela Steam.
- `chega`: quanto do que a outra pessoa mandou chegou. A perda é o que falta para 100%.

Cada pessoa vê as conexões dela com o anfitrião e com cada um dos outros.
No fim, cada um manda a pasta `logs`, cujo caminho está no `LEIA-ME.txt`.
O jogo guarda os últimos 50 registros, um por vez que foi aberto.
Num registro do Linux, os erros com `tree_exited` são inofensivos: aparecem quando alguém sai de uma sala (`CONTRACTS.md` §5.1).

## No dia

Anote ao lado de cada passo o que aconteceu, com a hora.
"Convidado" é quem não abriu a sala.

1. [ ] **Instalar.** Cada um segue só o `LEIA-ME.txt`.
   - Deve acontecer: o menu abre com a versão no canto de cima, os magos passando de vassoura ao fundo e sem o aviso para abrir a Steam.
   - Anote: sistema, placa de vídeo, quanto tempo levou, onde alguém travou, e se o Windows ou o antivírus reclamou.
2. [ ] **Convite.** O anfitrião cria a sala e clica no nome de um amigo, que está com o jogo aberto e aceita na conversa da Steam.
   - Deve acontecer: o amigo cai na sala sem digitar nada e some da lista de convites.
   - Anote: quanto demorou, e se o convite também apareceu por cima do jogo.
3. [ ] **"Entrar no jogo".** Os outros entram sem convite: na lista de amigos da Steam, botão direito no nome do anfitrião e "Entrar no jogo".
   - Deve acontecer: o mesmo do passo 2.
   - Durante uma partida também dá para convidar pelo orelhão da vila, na Ilha-Base.
4. [ ] **Relay em todas as conexões.** Com os 4 na sala, espere um minuto.
   - Deve acontecer: nos registros, cada pessoa tem 3 conexões, todas `pelo relay`. Entre dois convidados também.
   - Anote: o código do relay de cada par.
5. [ ] **Partida de 20 minutos.** Os 4 embarcam e voam juntos, sem ninguém sair.
   - Deve acontecer: ninguém cai, o jogo não fecha sozinho, e a vassoura não dá saltos.
   - Anote: o ping e a perda de cada par, inclusive entre dois convidados. O p95 do ping com uma pessoa sai do registro, pelo SteamID dela: `grep 7656119XXXXXXXXXX godot.log | grep -oP 'ping \K\d+' | sort -n | awk '{v[NR]=$1} END {print v[int(NR*0.95+0.5)]}'`.
6. [ ] **Voz.** Na mesma partida, dois convidados conversam a 2 m, a 10 m e a 25 m um do outro. Depois cada um experimenta o mudo, segurar para falar e o volume de um amigo (Esc abre os ajustes).
   - Deve acontecer: dá para entender a 2 m e a 10 m, a voz fica fraca a 25 m, e ninguém fala por cima do outro por causa do atraso.
   - Anote: as frases que não deram para entender e o ping do par naquela hora. Entre casas não há relógio comum para medir a voz, então estime o atraso: 200 ms mais metade do ping, o que bate com as duas medidas do M1.5 (`CONTRACTS.md` §7.4). O limite é 300 ms.
7. [ ] **Sair e voltar.** No meio do voo, um convidado de cada vez:
   - [ ] Fecha o jogo pela janela, abre de novo e volta por "Entrar no jogo".
   - [ ] Fecha o jogo pelo Gerenciador de Tarefas e volta do mesmo jeito, o mais rápido que conseguir. A conexão antiga ainda está aberta para os outros.
   - [ ] Desliga a internet por 20 s, liga e usa o botão "Voltar para a sala".
   - Deve acontecer: o mago dorme no assento com "(ausente)" no nome, e a pessoa volta para o mesmo assento em até 60 s, com voz e sem outro mago igual.
   - Anote: quantos segundos levou cada volta. Nos registros dos outros convidados, procure uma conexão nova `pelo relay` com quem voltou.
8. [ ] **Ligação recusada entre dois convidados.** A Steam só aceita uma ligação por par, então a volta rápida do passo 7, com a antiga ainda aberta, é a melhor chance de ver uma recusa. Repita aquela volta 5 vezes.
   - A recusa aparece no registro de um dos dois convidados, de um destes jeitos: `acabou` com o nome do outro, ou uma linha `ERROR:` que termina em `ERR_CANT_CREATE`, sem nome nem hora.
   - Deve acontecer: depois da última recusa há outra linha `pelo relay` com a mesma pessoa, e os dois se ouvem.
   - Anote: quantas recusas de cada tipo e o texto depois de cada `acabou`, ou "nenhuma recusa".
9. [ ] **Sala cheia.** Com os 4 na sala, a 5ª pessoa tenta "Entrar no jogo".
   - Deve acontecer: ela lê "Essa sala já está cheia.", e os 4 não percebem nada.
   - Anote: "sem 5ª pessoa", se for o caso.
10. [ ] **O anfitrião fecha a sala.** Primeiro fechando o jogo no meio da partida. Depois ele abre o jogo, cria outra sala, espera todos no lobby e usa o botão "Sair da sala".
    - Deve acontecer: nas duas vezes todos os convidados voltam ao menu e leem "O anfitrião fechou a sala.".
    - Anote: quanto demorou para cada um. Na Steam essa despedida nunca foi medida.
11. [ ] **Sala que já fechou.** Um convidado aceita um convite antigo, com a sala fechada e o jogo do anfitrião aberto.
    - Deve acontecer: em até 15 s ele lê "Essa sala não respondeu.".
12. [ ] **Versão diferente.** Se houver duas builds, alguém com a antiga tenta entrar.
    - Deve acontecer: ele lê as duas versões no menu, e a sala não percebe.
13. [ ] **A mesma ilha para todos.** Em 3 noites, os 4 entram juntos na primeira sala do mercado, param na porta e cada um tira uma foto da tela.
    - Deve acontecer: nas 4 fotos de cada noite a sala é a mesma, com as caixas e as armadilhas nos mesmos lugares. De uma noite para a outra a ilha muda.
    - Anote: o que não bateu, com as fotos.

## Versão 0.4.0: o que testar e ouvir

Estas novidades pedem ouvido de gente de fora, não de quem faz o jogo.
O número 0.4.0 aparece no canto do menu e do lobby.

### O que é novo

- **Voz abafada atrás de porta fechada.**
  A voz de um amigo dentro do escritório do gerente, com a porta fechada, sai abafada para quem está do lado de fora.
  Ao abrir a porta, ela volta clara, com o eco do lugar onde o amigo está.
- **Ecos por lugar.** Corredor, câmara fria e escritório já têm eco próprio. Falta alguém ouvir se ele soa certo.
- **Último minuto da tempestade.**
  O zumbido fica distorcido e a música sai desafinada.
  Deve parecer tenso, sem machucar os ouvidos.
- **68 sons novos.**
  Os efeitos foram refeitos como arquivos de áudio nivelados.
  Nenhum foi ouvido por uma pessoa de fora ainda.
- **Arena montada em quadros.** Ao entrar numa partida, a tela trava menos, porque a ilha é montada um módulo por quadro.
- **Shaders prontos na build.** A primeira partida não deve parar para compilar shaders, no Windows e no Linux.

### Ouvir a 0.4.0

1. [ ] **Porta do escritório.** Um amigo fica dentro do escritório com a porta fechada, e o outro do lado de fora, encostado na porta. Depois a porta abre.
   - Deve acontecer: a voz de dentro sai abafada com a porta fechada, e clara assim que a porta começa a abrir.
   - Anote: se deu para entender as frases, se o abafamento ficou forte ou fraco demais, e a hora de cada mudança.
2. [ ] **Ecos.** Um amigo fala em cada lugar, e o outro escuta de perto: no corredor, na câmara fria e no escritório.
   - Deve acontecer: cada lugar soa diferente, com um eco que combina com o espaço.
   - Anote na linha de cada lugar: certo, exagerado ou sem graça, e o que ouviu.
   - Corredor: ______________________________________________
   - Câmara fria: ___________________________________________
   - Escritório: ____________________________________________
3. [ ] **Último minuto da tempestade.** Deixe a tempestade chegar ao último minuto, com o som ligado e o volume normal.
   - Deve acontecer: o zumbido e a música desafinada criam tensão, sem doer nos ouvidos.
   - Anote: se deu tensão, se doeu, e em que segundo.
   - O que ouviu: ___________________________________________
4. [ ] **68 sons, por onde se ouvem.** Ouça cada som no lugar do jogo onde ele toca. Marque na tabela se ele soa errado, se está alto ou baixo demais, e o que ouviu.
   - Deve acontecer: cada som combina com a ação, sem estourar nem sumir.
   - Anote: a linha inteira, com a hora se for o caso. "Não ouvi" também se escreve.

#### Mago e corpo

Ouça onde se ouve: o que se ouve no próprio mago.

| Som | Errado? | Alto ou baixo demais? | O que ouviu |
| --- | --- | --- | --- |
| `footstep` | | | |
| `jump` | | | |
| `land` | | | |
| `tumble` | | | |
| `hat_detach` | | | |
| `beard_detach` | | | |
| `hat_bounce` | | | |
| `grab` | | | |
| `throw` | | | |
| `effort_grunt` | | | |
| `effort_light` | | | |
| `pant` | | | |
| `chute_open` | | | |
| `pocket_horn` | | | |

#### Vassoura, cesto e guincho

Ouça onde se ouve: o voo, o cesto e o guincho.

| Som | Errado? | Alto ou baixo demais? | O que ouviu |
| --- | --- | --- | --- |
| `board` | | | |
| `disembark` | | | |
| `seat_swap` | | | |
| `anchor` | | | |
| `anchor_release` | | | |
| `shield_up` | | | |
| `shield_hit` | | | |
| `winch_fire` | | | |
| `winch_catch` | | | |
| `crane_lock` | | | |
| `arcane_horn` | | | |
| `cargo_lost` | | | |
| `turbo_loop` | | | |

#### Vento e travessia

Ouça onde se ouve: as rajadas e os baús que voam.

| Som | Errado? | Alto ou baixo demais? | O que ouviu |
| --- | --- | --- | --- |
| `gust_breath` | | | |
| `gust_blow` | | | |
| `balloon_pop` | | | |

#### Mercado e caixas

Ouça onde se ouve: as caixas, a loja e a doca.

| Som | Errado? | Alto ou baixo demais? | O que ouviu |
| --- | --- | --- | --- |
| `register_rattle` | | | |
| `toaster_pop` | | | |
| `toaster_buzz` | | | |
| `conveyor_hum` | | | |
| `extinguisher_jet` | | | |
| `fragile_impact` | | | |
| `truck_horn` | | | |
| `generator_start` | | | |
| `generator_hum` | | | |

#### Escritório, Contrato e portas

Ouça onde se ouve: a mesa de carimbo, as portas e as persianas.

| Som | Errado? | Alto ou baixo demais? | O que ouviu |
| --- | --- | --- | --- |
| `stamp` | | | |
| `seizure_stamp` | | | |
| `door_tick` | | | |
| `shutter` | | | |
| `weight_plate` | | | |

#### Criaturas e armadilhas

Ouça onde se ouve: os pombos, o fiscal, o manequim e as armadilhas.

| Som | Errado? | Alto ou baixo demais? | O que ouviu |
| --- | --- | --- | --- |
| `pigeon_dive` | | | |
| `pigeon_steal` | | | |
| `squawk` | | | |
| `inspector_whistle` | | | |
| `mannequin_grab` | | | |
| `mannequin_step` | | | |
| `spring` | | | |
| `seesaw` | | | |
| `fan_wind` | | | |

#### Magias e Sombra de Fenda

Ouça onde se ouve: as quatro magias, a fenda e a queda.

| Som | Errado? | Alto ou baixo demais? | O que ouviu |
| --- | --- | --- | --- |
| `spell_copy` | | | |
| `spell_float` | | | |
| `spell_magnet` | | | |
| `spell_push` | | | |
| `spell_swap` | | | |
| `rift_whisper` | | | |
| `abyss_return` | | | |

#### Telas, sinais e rádio

Ouça onde se ouve: menus, chamadas e a Rádio Fenda FM.

| Som | Errado? | Alto ou baixo demais? | O que ouviu |
| --- | --- | --- | --- |
| `ui_click` | | | |
| `ui_confirm` | | | |
| `ui_denied` | | | |
| `ping_call` | | | |
| `ring_success` | | | |
| `bell` | | | |
| `radio_chime` | | | |
| `radio_voice` | | | |

5. [ ] **Uma noite só com controle físico.** Cada um joga a noite inteira com um controle de verdade, sem teclado nem mouse. O teste anterior usou um controle simulado, então este é o primeiro com um físico.
   - Deve acontecer: dá para fazer tudo: andar, voar, pegar, vender, abrir o Contrato e sair do menu.
   - Anote: o modelo do controle, cada botão que faltou ou fez outra coisa, e quantas quedas.

## O que o app de testes da Valve deve atrapalhar

O jogo usa o app 480 ("Spacewar"), que é da Valve e de todos os desenvolvedores, até ter o próprio.
Anote o que aconteceu de verdade em cada linha: é o que decide a pressa de ter um app próprio.

| O que observar | O que esperamos |
| --- | --- |
| Nome na lista de amigos | "Spacewar", não BROOMMATES |
| Convite aceito com o jogo fechado | Não abre o BROOMMATES; a Steam pode querer abrir ou instalar o Spacewar |
| Sobreposição da Steam (Shift+Tab) por cima do jogo | Pode não abrir, porque o jogo não foi aberto pela Steam. O convite chega pela conversa do mesmo jeito |
| Conta que nunca usou o app 480 | Não sabemos se funciona de primeira. Se o menu pedir para abrir a Steam com ela aberta, anote e mande o registro |
| Convite de alguém que não está neste teste | O jogo ignora o que não for sala dele |
| Instalar e atualizar pela Steam | Impossível: por isso o zip, trocado à mão a cada versão |

## Grupos sem desenvolvedor

**Quem:** pelo menos 3 grupos de amigos, de 2 a 4 pessoas cada, que nunca jogaram.
Varie o tamanho: um de 2, um de 3 e um de 4 dizem mais do que três iguais.
Dois deles precisam jogar o Ciclo 1 inteiro, que tem três noites: é a amostra do gate M2.
Ninguém que faz o jogo entra na sala nem na conversa do grupo.

### Antes de cada grupo

1. [ ] Mande o zip a cada um e diga só duas coisas: quem abre a sala, e que reservem uma hora e joguem pelo menos 30 minutos.
   Não explique o jogo.
   Quem abre a sala é sempre a mesma pessoa, porque o progresso do grupo fica no computador dela.
2. [ ] Peça a uma pessoa do grupo que grave a tela com o som, se todos concordarem.
   Sem gravação, uma pessoa do grupo anota a hora de cada coisa da lista abaixo.
3. [ ] Combine onde o grupo chama você se travar de vez.
   Cada resposta sua conta como ajuda.

### O que anotar

Uma ficha por grupo, com a hora de cada coisa.

- [ ] **Ajuda dada:** cada instrução que não veio das placas nem da tela do jogo: o que perguntaram, o que você respondeu e em que noite. "Nenhuma" também se escreve.
- [ ] **O que travou:** o jogo fechou, alguém ficou preso, ou o grupo não teve como seguir. Guarde a pasta `logs` de todos.
- [ ] **O ciclo inteiro:** marque o que o grupo fez sem ajuda: sair, voar, transcrever, voltar, vender, guardar uma página, comprar uma melhoria, entrar no Ciclo 2.
- [ ] **Duração:** da partida da vassoura até a venda, em cada noite, e a sessão inteira.
- [ ] **Progresso guardado:** antes de fechar, quem abriu a sala ergue o Contrato (tecla G) e tira uma foto da tela. Ao reabrir, tira outra. Noite, ciclo e moedas têm de ser os mesmos.
- [ ] **Momento engraçado:** o que fez o grupo rir sem ninguém ter planejado, e a hora da primeira risada.
- [ ] **Susto:** o que assustou, e quem.
- [ ] **Quedas:** quantas em cada noite.
- [ ] **Em cada assento:** alguém ficou sem ter o que fazer? Quem, e quando? O grupo combinou as manobras falando, sem o jogo pedir?
- [ ] **Renda por noite:** peça a quem abriu a sala o `economy_log.csv`, que fica ao lado da pasta `logs`. O jogo escreve uma linha por noite vendida, sem dizer quem jogou (`CONTRACTS.md` §8.1). As colunas são `players` (o tamanho do grupo), `cycle`, `night`, `income` (a renda), `quota` (a cota) e `outcome` (se pagou).

### No fim da sessão

Pergunte a cada pessoa, em separado, para uma não copiar a outra:

1. [ ] "Você jogaria de novo amanhã?" Só vale sim ou não.
2. [ ] "Qual foi o momento mais engraçado?"
3. [ ] "Teve algum susto? Qual?"
4. [ ] "Conte uma coisa que deu errado." Anote se virou história ou se alguém levou a culpa.

### Nos 7 dias seguintes

Não lembre nem convide ninguém: cobrança estraga esta medida.
No oitavo dia, pergunte se o grupo jogou de novo e peça outra vez o `economy_log.csv`, onde `day_utc` traz o dia de cada noite.
Conta o grupo que jogou, ou que pediu para jogar, sem ser cobrado.

### Resultado

Uma linha por grupo:

| Grupo | Pessoas | Ajudas | Travou | Ciclo inteiro | 2ª noite, min | Sessão, min | Progresso guardado | Engraçado | Susto | Renda por noite | Cota do Ciclo 1 | Jogaria amanhã | 2ª sessão em 7 dias |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A | | | | | | | | | | | | _ de _ | |
| B | | | | | | | | | | | | _ de _ | |
| C | | | | | | | | | | | | _ de _ | |

- Compare a renda só entre grupos do mesmo tamanho: a cota de 2, 3 e 4 pessoas é diferente.
- A cota do Ciclo 1 se escreve "paga por X de Y grupos". Com menos grupos do que a tabela de gates pede, não vira percentual.
- Vale a primeira tentativa de cada grupo no Ciclo 1. Quem não paga e tenta de novo não conta duas vezes.

## Depois

1. [ ] Junte os registros de todos e as anotações.
2. [ ] Compare com as linhas do M1, M2, M3 e de diversão em "Gates mensuráveis" e escreva o resultado no item de cada GATE, em [`docs/progress/m3.md`](progress/m3.md), com a contagem crua.
3. [ ] Passe para a §7.1 do `CONTRACTS.md` os números medidos e tire de "não provado" o que ficou provado.
4. [ ] Cada falha vira um item próprio, com o trecho do registro.
