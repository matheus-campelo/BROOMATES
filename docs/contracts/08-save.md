## 8. Save e Persistência

- Um save local por instalação em `user://save.json`, escrito só pelo host/dono da progressão do grupo; clientes não escrevem economia.
- Schema mínimo versionado: `{ "version": 2, "balance": int, "cycle": int, "night": int, "quota_target": int, "torn_pages": { "<spell_id>": int }, "equipped_pages": [String], "broom_id": String, "cosmetics_unlocked": [String], "cosmetics_equipped": { "hat": String, "beard": String }, "cosmetics_of_guests": { "<identidade estável>": { "hat": String, "beard": String } } }`. As configurações ficam fora dele, em `user://settings.cfg` (abaixo).
- Escrita atômica: gravar em `save.json.tmp`, ler de volta e conferir, mover o save atual para `save.json.bak` e só então renomear o novo. Se o jogo morrer em qualquer ponto, o save ou o backup está inteiro. Save corrompido/ilegível → carrega o backup; sem backup → começa novo sem travar o boot e registra o ocorrido no log.
- **O que é ilegível (M2.2):** JSON quebrado, campo que falta ou tem outro tipo, noite fora de 1 a 3, ou `version` que este jogo não conhece, como a de um jogo mais novo. O arquivo ilegível não é apagado: o próximo save o move para `save.json.unread`, e o backup bom continua sendo o backup.
- **Versão 2 (M3.11):** entrou `cosmetics_of_guests`, o que cada convidado usa.
  O save da versão 1 abre inteiro, com todos os convidados vestidos como vieram, e o arquivo só passa para a versão 2 na próxima gravação, que deixa o antigo como backup.
  Um jogo mais antigo não lê a versão 2: ele abre o backup, se ainda for da versão 1, ou começa do zero.
  A identidade no save é a estável do §7, a mesma que os outros clientes recebem. A credencial que a prova não vai para o save.
- **Limite (M2.2):** o Godot não tem como mandar o disco gravar na hora. Uma queda de energia logo depois de salvar pode estragar o arquivo mais novo, e aí vale o backup.
- **Fechar no meio da noite:** o save guarda a noite, não a fase. Ao voltar, o grupo está em casa antes daquela noite, com as moedas que tinha ao fechar, como já acontece ao sair da sala (§5.3).
- Mudança de schema incrementa `version` e traz migração em `SaveFile`, testada com um arquivo de verdade da versão anterior (`tests/save_file_tests.gd`), no mesmo PR.
- Game over do save (cota não paga, GDD §2.1): zera ciclo/saldo/upgrades conforme o GDD, **mantém** cosméticos desbloqueados e páginas arrancadas (§4.4). `balance` pode ser negativo: é a dívida de um resgate.
- Configurações são locais e ficam em `user://settings.cfg`, fora do save de progressão.
  `SettingsFile` lê o arquivo de novo antes de gravar para preservar as escolhas das outras seções.
  O painel aplica cada ajuste assim que consegue salvá-lo.
  - `[audio]`: `Master`, `SFX`, `Ambience`, `Music`, `UI` e `Voice` guardam de 0 a 100% do volume original de cada canal (inteiro, padrão 100).
    Zero silencia o canal, não o microfone.
  - `[interface]`: `language` guarda `pt_BR` (padrão) ou `en` (§14).
  - `[graphics]`: `preset` guarda o nome da opção de `graphics_preset.gd` (padrão `MEDIUM`), não sua posição na lista.
    `--preset=low`, `--preset=medium` ou `--preset=high` escolhe o valor inicial da cena sem gravá-lo.
  - `[camera]`: `sensitivity` multiplica o giro da câmera pelo mouse e pelo analógico direito (inteiro de 25 a 200%, padrão 100).
  - `[accessibility]`: `camera_shake` e `captions` são booleanos, ambos ligados por padrão.
    Desligar o tremor mantém a abertura do campo de visão no turbo.
    `caption_size` vale 24, 32 ou 40 pixels na referência de 1080p (padrão 24) para as legendas de sons.
  - `[voice]`: `push_to_talk` (bool), `input_device` e `output_device` (nome do aparelho; `Default` segue o sistema).
    Se o aparelho salvo estiver desligado, o jogo usa o do sistema até ele voltar.
  - `[volumes]`: volume de cada amigo, de 0 a 2, com a identidade estável (§7) como chave.
    Quem está em 1 não aparece nessa seção.
- `user://identity.key` (M1.7) é quem o jogador é na rede local (§7). Apagar o arquivo faz dele outra pessoa para os amigos; copiá-lo para outro PC deixa os dois com a mesma identidade.
- **Save mora no host (decisão aprovada, 24/12/2026):** o progresso do grupo fica no computador de quem abre a sala, e o MVP não tem ferramenta para levá-lo a outro. Se o grupo trocar de host, ele joga com o save do novo host. Os grupos precisam saber disso antes do gate de diversão, não descobrir jogando.

### 8.1 Registro da economia (M3.11)

`user://economy_log.csv` guarda quanto cada noite vendida rendeu, para recalibrar a cota (GDD §6.2).
Quem escreve é o `EconomyLog` (`scenes/world/economy_log.gd`), chamado pela `NightSale` do host.
**O jogo não envia o arquivo a lugar nenhum e não o lê.**
Ele também não diz quem jogou: nem nome, nem identidade, nem endereço.

Uma linha por noite vendida, colunas separadas por `;`, na ordem de `EconomyLog.COLUMNS`:

| Coluna | O que é |
| --- | --- |
| `day_utc` | A data, `AAAA-MM-DD` em UTC |
| `version` | A versão do jogo, porque preço e loot mudam entre versões |
| `room` | A seed da sala: junta as noites de um grupo enquanto a sala existe |
| `players` | 2, 3 ou 4: quantos estavam na sala quando a vassoura saiu, até quem ainda carregava a partida, como na conta da cota. Quem caiu no caminho conta, porque a cota não baixa por isso |
| `cycle`, `night` | O ciclo e a noite, de 1 a 3 |
| `route` | Os `id` dos modificadores da rota, com `+` entre eles |
| `daily` | 1 na Expedição Diária |
| `copies`, `torn` | Quantas magias o livro vendido tinha, e 1 se o grupo guardou uma página |
| `book_coins`, `loot_coins`, `income` | O que o livro rendeu, o que o loot rendeu e a soma |
| `balance` | O saldo logo depois da venda, antes de a cota ser cobrada |
| `fee`, `quota` | A Taxa de Vistoria e a cota do ciclo |
| `outcome` | `night`, ou na terceira noite `quota_paid` ou `quota_missed` |
| `balloon_chests` | Quantos baús de balão (§4.5) havia quando a vassoura saiu, pescados ou não. As noites com eles podem render mais e não se misturam com as que não têm |

- **Só jogo de verdade:** o treino no mesmo PC não grava, e um script de `SceneTree` só grava se escolher outro `EconomyLog.path`.
- **Disco recusou:** a venda segue e o log do jogo ganha um aviso. Se o disco enche no meio da linha, o pedaço dela sai do arquivo, para não estragar a da noite seguinte.
  Um arquivo que ficou vazio ganha o cabeçalho na próxima noite.
- **Como usar:** a meta é 65 a 75% dos grupos pagarem o Ciclo 1, contada separada para 2, 3 e 4 jogadores.
  Uma linha com `cycle` 1 e `night` 3 é uma tentativa, não um grupo: quem não paga volta ao Ciclo 1 e deixa outra.
  O arquivo também não diz quem é o grupo, e `room` muda a cada sala.
  Por isso cada grupo do playtest conta uma vez só, pela primeira dessas linhas que ele deixou, achada com as anotações das sessões; o percentual é a parte dos grupos em que ela diz `quota_paid`.
  Só se declara um percentual com 20 grupos ou mais (`docs/PROGRESS.md`, "Gates mensuráveis"); antes disso, só a contagem crua.

`tests/economy_log_check.gd` confere as linhas de vendas de verdade com 2, 3 e 4 jogadores.

