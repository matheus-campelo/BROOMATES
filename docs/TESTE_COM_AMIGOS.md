# TESTE COM AMIGOS

Roteiro do primeiro teste do jogo com contas Steam reais, entre casas diferentes.
Até aqui, tudo o que depende da Steam só foi provado com um substituto dela ([`docs/contracts/07-network.md`](contracts/07-network.md)).
Os números que aprovam ou reprovam o gate M1 vivem só no [`docs/progress/gates.md`](progress/gates.md); este roteiro diz como colher cada um.

**Quando:** depois do M3, com todas as regras do jogo prontas.
Não espera arte nem som finais: eles são do M4, que só abre se este teste aprovar.
**Quem:** 4 pessoas, cada uma com a própria conta Steam, em pelo menos 2 casas (melhor 4).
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

## Depois

1. [ ] Junte os registros de todos e as anotações.
   Peça também a quem abriu a sala o `economy_log.csv`, que fica ao lado da pasta `logs`: ele diz quanto cada noite rendeu, sem dizer quem jogou (`CONTRACTS.md` §8.1).
2. [ ] Compare com a linha do M1 em "Gates mensuráveis" e escreva o resultado no item do GATE M1 do `PROGRESS.md`, com a contagem crua.
3. [ ] Passe para a §7.1 do `CONTRACTS.md` os números medidos e tire de "não provado" o que ficou provado.
4. [ ] Cada falha vira um item próprio, com o trecho do registro.
