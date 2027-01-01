## 5. Autoloads e Sinais Canônicos

> **Atenção:** Nenhum autoload deve ser registrado em `project.godot` (`[autoload]`) antes que o respectivo script exista e esteja validado no CI.

| Singleton | Caminho | Responsabilidade | Sinais canônicos previstos |
| --- | --- | --- | --- |
| `GameManager` | `res://autoload/game_manager.gd` | Estado da partida, ciclo de 3 noites, cota e timer da Tempestade Arcana | `phase_changed(new_phase: StringName)`, `night_started(cycle: int, night: int)`, `storm_timer_updated(seconds_left: float)`, `storm_expired()` (os dois saem em todos os computadores, §5.3) |
| `NetworkManager` | `res://autoload/network_manager.gd` | ENet (LAN dev) / Steam P2P (externo), lobby host/join, RPCs e seed | `peer_connected_game(peer_id: int)`, `peer_disconnected_game(peer_id: int)`, `seed_synced(world_seed: int)`, `connection_state_changed(state: StringName)`, `match_started()` |
| `EconomyManager` | `res://autoload/economy_manager.gd` | Sinergias do Grimório, página arrancada (teto 2 equipadas), saldo e upgrades | `balance_changed(new_balance: int)`, `quota_updated(paid: int, target: int)`, `torn_page_saved(spell_id: StringName)`, `cycle_quota_result(success: bool)`, `progress_changed()` |
| `NoiseSystem` | `res://autoload/noise_system.gd` | Pulsos de ruído com raio por fonte (buzina 25m, quebra 15m, registradora 12m, torradeira/transcrição 10m, corrida 6m), só no host (§5.5) | `noise_emitted(origin: Vector3, radius: float, source_tag: StringName)` |
| `AudioManager` | `res://autoload/audio_manager.gd` | Todo som do jogo: pool de SFX 3D, sons de tela, ambiência e música; troca de ambiência por módulo quando houver módulos | `sfx_played(sfx_id: StringName)`, `caption_heard(caption: String, at: Vector3)`, `ambience_changed(zone_id: StringName)`, que sai a cada `set_zone(zone_id)`. A `cold_storage` cala a música (M3.3) |
| `Voice` | `res://scenes/voice/proximity_voice.tscn` | Voz dos jogadores da sala, do lobby ao fim da partida (§7.4); registrado no M2.21 | `voice_added(voice: WizardVoice)` |
| `SaveManager` | `res://autoload/save_manager.gd` | Progresso do grupo entre uma abertura do jogo e a outra (§5.4 e §8); só o host escreve | `save_loaded(version: int)`, `save_written()`, `save_recovered(from_backup: bool)` |

O CI confere cada script sozinho, sem os autoloads, então os nomes deles não existem ali.
Pegue o nó com `get_node(^"/root/NetworkManager")`, tipado pela classe: `NetworkManagerNode`, `AudioManagerNode`, `GameManagerNode`, `EconomyManagerNode`, `SaveManagerNode`, `NoiseSystemNode`.

### 5.1 `NetworkManager` (M1.1)

| Membro | Contrato |
| --- | --- |
| `create_room()`, `join_room(address: String)`, `leave_room()` | Entrar e sair de uma sala. O resultado chega pelos sinais. `address` é o IP no ENet e o SteamID64 do host na Steam |
| `transport: NetworkTransport` | Steam quando ela está aberta e conectada, ENet quando não está. `-- --lan` na linha de comando força o ENet; quem define `transport` antes do `_ready` escolhe no lugar dele. As telas só perguntam `uses_invites()` |
| `state: StringName` | `&"offline"`, `&"connecting"`, `&"hosting"`, `&"connected"` (constantes na classe) |
| `last_error: StringName` | Por que a sala acabou ou não abriu: `&"cannot_host"`, `&"bad_address"`, `&"unreachable"`, `&"room_full"`, `&"wrong_version"`, `&"host_left"` (o host fechou a sala), `&"connection_lost"` (o host sumiu sem se despedir), `&"network_lost"` (só no host: o computador dele ficou sem rede); vazio quando o jogador saiu por vontade própria |
| `lost_room: String` | Endereço da sala de onde este jogador caiu, até entrar numa sala de novo. O menu mostra "Voltar para a sala" enquanto não está vazio |
| `world_seed: int` | Sorteada pelo host ao abrir a sala, igual em todos; 0 fora de sala. Dela sai a ilha de cada noite (§7.12) |
| `peer_at(slot: int)`, `slot_of(peer_id: int)` | Lugar de 0 a 3, com o host sempre no 0. O lugar decide a cor do mago (`WizardPalette`); quem entra ocupa o primeiro livre. Quem cai durante a partida continua dono do lugar, que fica com `peer_at` 0, e volta para ele com outro `peer_id` (M1.7). No lobby o lugar fica livre na hora |
| `person_of(peer_id: int)`, `has_person(person: String)` | A identidade estável de quem está na sala (§7) e se ela tem um lugar aqui, mesmo ausente |
| `door: RoomDoor` | Confere versão e identidade antes de alguém entrar (§7). `version` é a deste jogo; `host_version`, a da sala que recusou |
| `start_match()`, `playing: bool`, `match_started()` | O host chama `start_match()` quando a arena dele já carregou; os outros ouvem `match_started` e vão atrás. `playing` volta a `false` ao sair da sala (M1.2) |
| `free_kept_slots()` | Só no host: quem caiu e não voltou perde o lugar. O `GameManager` chama no fim da noite (M2.1) |

- **Ordem dos sinais ao entrar:** `connection_state_changed`, `seed_synced`, `peer_connected_game` e, se a partida já começou, `match_started`. `peer_connected_game` sai uma vez por jogador na sala, inclusive o próprio. Quem volta tão rápido que o host ainda não tinha visto a queda aparece como `peer_disconnected_game` do `peer_id` antigo e `peer_connected_game` do novo.
- **Ordem ao sair ou cair:** `peer_disconnected_game` de cada um, depois `connection_state_changed(&"offline")`, com `last_error` já preenchido.
- **Erro inofensivo ao sair de uma sala:** no jogo exportado para Linux, o registro ganha um `Attempt to disconnect a nonexistent connection from '…'. Signal: 'tree_exited', callable: ''.` para cada nó que trocou RPC, como `NetworkManager`, `WizardCrew`, `BroomSync`, `CrateSync` e `Voice`. Vale para o host e para o convidado, do lobby ou da partida. Quem entra numa segunda sala vê também `Signal 'tree_exited' is already connected to given callable '' in that object.`. É um defeito do Godot 4.7.2: nas builds de release, o cache de RPC não reconhece a ligação que ele mesmo fez ([PR #123998](https://github.com/godotengine/godot/pull/123998), corrigido no 4.8). O cache é esvaziado do mesmo jeito, e o que sobra é uma ligação por autoload, que não aumenta: depois da segunda sala, a contagem de objetos e de nós foi a mesma da primeira. No Windows não apareceu em nenhuma de 16 saídas de convidado. Só estas duas mensagens, com `tree_exited` e `callable` vazio, podem ser ignoradas.
- **Convite aceito (M1.6):** `transport.invite_accepted` chama `join_room` de qualquer lugar do jogo, sem passar por tela nenhuma. Quem estiver numa cena de jogo sai dela: o nó `InviteExit` da `arena_base.tscn` volta ao menu quando o estado vira `&"connecting"`, ou já está assim quando a cena abre, e o menu mostra a busca. Numa partida em rede a sala acaba antes, e quem volta ao menu é o `WizardCrew`; o `InviteExit` então não faz nada, para o menu não abrir duas vezes. Cena de partida que não herde da `arena_base.tscn` precisa do mesmo nó, e uma transição que leve a outra cena para quando o convite chega (`_show_search` no menu).
- **Troca de cena:** nunca chame `change_scene_to_*` de um tween ou de um `create_timer`, nem com `call_deferred`. O Godot põe a cena nova na árvore antes de rodar os tweens e timers do quadro, então a troca só acontece no quadro seguinte, e o que fica na tela enquanto a arena carrega é um quadro sem cena, todo cinza. O `Curtain` do menu espera o próximo `process_frame`.

### 5.2 `AudioManager` (M2.8)

Registrado no `project.godot`.
É o único caminho de som do jogo, com exceção da voz (§7.4): nenhuma cena cria player, bus ou música próprios.
Pegue o nó com `get_node(^"/root/AudioManager")`, tipado por `AudioManagerNode` (§5).

| Membro | Contrato |
| --- | --- |
| `play_at(sfx_id, at, intensity = 1.0, pitch = 1.0) -> bool` | Toca no mundo, no bus `SFX`. `intensity` vai de 0,2 a 1,6. `false` se o banco não tem o som |
| `play_ui(sfx_id, intensity = 1.0, pitch = 1.0) -> bool` | Toca só para quem está neste computador, no bus `UI` |
| `player_on(sfx_id, owner) -> AudioStreamPlayer3D` | Um player próprio, filho de `owner`, para som que acompanha algo ou pode ser cortado no meio (o turbo e a transcrição de 3 s). Quem pediu toca e para |
| `announce(sfx_id, words)` | Toca como `play_ui` e emite `caption_heard` com `words`: um aviso que todos ouvem, estejam onde estiverem (§7.16) |
| `music_on(owner, reach_m) -> AudioStreamPlayer3D` | A música do jogo saindo de algo do mundo, no bus `Music`, ouvida só a até `reach_m`. Quem pediu toca e para |
| `set_excitement(value)` | De 0 a 1: a música sobe com o voo |
| `set_storm(value)` | De 0 a 1, o quanto a tempestade está perto (§7.16): a ambiência fica mais alta, mais aguda e distorce até virar zumbido, e a música sobe como no voo e perde a afinação. Leva 1,5 s para ir de ponta a ponta |
| `set_zone(zone_id)` | Onde está quem joga. Nas de `SILENT_ZONES`, hoje só a `cold_storage`, a música some em 1,5 s e fica a ambiência. Vazio é o resto do jogo |
| `ambience_changed(zone_id)` | Sai a cada `set_zone` |
| `sfx_played(sfx_id)` | Sai a cada som tocado por `play_at` e `play_ui` |
| `caption_heard(caption, at)` | Sai quando `play_at` toca um som que tem `caption`, e a cada `announce`, com `at` em `Vector3.INF`: um som que vem de toda parte. A `CaptionList` escreve no canto da tela (§7.8) |

- **Os sons são arquivos (M4.7b):** cada um é uma entrada (`SfxData`) de `data/audio/sfx_bank.tres`, com os OGG dele (um por take), o volume na mixagem, a variação de tom, se repete e a legenda. Os arquivos saem de `tools/audio/build_sfx.py` (§10). Som novo é uma função ali e uma entrada no banco, sem código no jogo.
- **Legenda (M2.13):** é o campo `caption` da entrada, em português e curto. Só tem legenda o que o jogador precisa saber: hoje "Tombo", "Buzina", "Carga caiu", "Algo quebrou", "Buzina de caminhão", "Torradeira", "Gerador ligado", "Mina de mola", "Placa de peso", "Porta fechando", "Gangorra", "Rajada chegando", "Pombo mergulhando", "Pombo roubou algo", "Apito do Fiscal", "Carimbo de apreensão", "Passo de manequim", "Manequim agarrou alguém" e "Sombra de Fenda". Som novo ganha a dele preenchendo o campo, sem código.
- **Eco por lugar (M4.7a):** os módulos cobertos têm uma `AcousticZone` (`scenes/world/acoustic_zone.tscn`, `Area3D` na layer 12) com um `place`: `AISLE` (módulos 2 a 5, 7, 8 e 10), `COLD_ROOM` (6) ou `OFFICE` (9). O céu aberto não tem zona nem eco. Som do `AudioManager` dentro dela vai também para o bus `ReverbAisle`, `ReverbCold` ou `ReverbOffice`, que saem no `SFX`. A voz usa `VoiceAisle`, `VoiceCold` ou `VoiceOffice`, ou o `VoiceMuffled` atrás de uma porta fechada, que saem no `Voice` (§7.4).
- **Cesto (M4.7a):** quando a carga cai, toca `cargo_lost`, com a legenda "Carga caiu". `BroomCargo.cargo_slid(false)` sai tanto na batida em voo quanto no pouso duro, e o host avisa os clientes por ele.
- **Quem ouve a arena:** o `AudioDirector` de cada arena liga os sinais do jogo aos sons e não toca nada sozinho. Som nunca trafega na rede: cada computador toca o que vê acontecer.
- **Sem corte e sem *clipping*:** são 32 vozes, e o `Master` tem um limitador em −1 dBFS. O `audio_sfx_check.gd` confere os dois com os 17 sons de quatro magos arremessados de uma vez, ouvidos a 1 m.
- **Fechar o jogo:** a janela e o botão "Sair" passam pelo mesmo lugar, a notificação `NOTIFICATION_WM_CLOSE_REQUEST`. O `AudioManager` pausa o jogo, para todos os sons, espera o Godot soltar cada um (até 0,1 s nas medidas, 0,5 s no máximo) e só então chama `quit()`. Quem criar outro jeito de fechar propaga essa notificação a partir da raiz e nunca chama `quit()` direto: no Godot 4.7.2, som que ainda toca no fim fica para trás com o aviso `ObjectDB instances were leaked at exit`, e a voz de um amigo fica nas mãos do motor depois de o two-voip já ter saído da memória. A correção sai no 4.9 ([PR #122742](https://github.com/godotengine/godot/pull/122742)). Quem guarda o playback de um player, como a voz (§7.4), solta-o nessa mesma notificação. O `tests/close_check.gd` confere os dois jeitos em jogos de verdade.

### 5.3 `GameManager` e `EconomyManager` (M2.1)

Só o host decide com os dois.
Nos clientes eles repetem o que o host conta: o relógio da tempestade, a noite, o saldo, a cota, a vassoura, as páginas e os cosméticos do grupo.
É deles que o Contrato (§7.7) e as telas que vierem leem, em qualquer computador.
Quem chama já conferiu quem pediu e a distância (§7).
Os dois são irmãos do `NetworkManager` e o acham pelo caminho `../`, porque os testes rodam vários jogos num processo só.

| Membro do `GameManager` | Contrato |
| --- | --- |
| `cycle`, `night`, `phase` | Ciclo a partir de 1, noite de 1 a 3, e `&"preparation"` (na Ilha-Base, antes de sair), `&"expedition"` (da saída até pousar de volta) ou `&"settlement"` (apuração) |
| `nights` | Quantas noites a partida já começou. Ao contrário de `night`, nunca volta atrás, nem quando o grupo perde o ciclo. Com a seed, decide a ilha (§7.12) |
| `daily` | O dia UTC, contado desde 1970, da Expedição Diária que o grupo escolheu; 0 na ilha do próprio grupo. Volta a 0 a cada noite nova |
| `visit(day)` | Troca a ilha da mesma noite: a da Expedição Diária daquele dia ou, com 0, de novo a do grupo. Só na preparação. Livro, magias, rotas e `nights` ficam como estão |
| `island_changed` | Só no host: há outra ilha para preencher, em toda noite nova e a cada `visit`, e no host ela já está de pé. Um convidado pode ainda não ter a dele. Quem põe peças, carrinhos, baús de balão e inimigos escuta este sinal |
| `count_players()` | Quantos estão ligados à sala, até quem ainda carrega a partida. Decide a cota na primeira noite e é o que o registro da renda anota (§8.1) |
| `depart()`, `come_home()`, `end_night()` | Um passo da noite cada um, nessa ordem. Fora da vez devolvem `false` e nada muda |
| `start_night(cycle, night)` | Põe o grupo em casa, antes daquela noite. É por aqui que o save (M2.2) retoma |
| `call_storm(seconds)` | Começa o relógio da raid. Só na expedição e uma vez por noite: pousar na ilha de novo devolve `false` e não dá mais tempo |
| `tell_storm(guest)` | Conta o relógio a quem entrou no meio da raid |
| `stamps`, `stamps_given()` | Os carimbos da última noite vendida, dois números para cada `NightStamps.Award`: o lugar de quem ganhou (-1 = ninguém) e quanto. Vazio antes da primeira venda. Quem os traz é a `NightSale` (§7.10), e quem os mostra é o verso do Contrato (§7.7) |

| RPC (`GameManager`) | Direção e modo | Parâmetros | Quando | Validação |
| --- | --- | --- | --- | --- |
| `share_storm` | host→todos, o host inclusive, `reliable` | `seconds_left: int` | Uma vez por segundo com a tempestade a caminho | Só o host pode chamar. Vira `storm_timer_updated` em cada computador, e em 0 também `storm_expired`, uma vez |
| `share_goods` | host→quem já está na sala, `reliable` | `pages: Dictionary[StringName, int]`, `equipped: Array[StringName]`, `cosmetics: Array[StringName]` (os comprados ou conquistados) | Logo antes de cada `share_night` | Só o host pode chamar. O cliente passa a ter os mesmos valores e emite `progress_changed`. O save do cliente não muda (§5.4) |
| `share_night` | host→quem já está na sala, `reliable` | `new_cycle: int`, `new_night: int`, `new_nights: int`, `new_daily: int`, `new_phase: StringName`, `balance: int`, `quota: int`, `broom_id: StringName` | A cada mudança de fase, de cota ou do que o grupo tem, e quando alguém entra na sala, no meio da noite inclusive | Só o host pode chamar. O cliente passa a ter os mesmos valores e emite os mesmos `phase_changed` e `quota_updated`; o primeiro sai também quando muda só `nights`, para quem entra, ou só `daily`. `night_started` continua só do host. O save do cliente não muda (§5.4) |

- **Quem chama:** a `Expedition` (§12.1), quando a vassoura sai da base, pousa na ilha e volta. Quem chama `end_night()` é a `NightSale` (§7.10), quando o grupo fecha a venda.
- **Fim do relógio:** mudar de fase, recomeçar a noite ou sair da sala o apaga. No 0, o `NightEnemies` do host solta a Sombra de Fenda (§7.15).

- **`end_night()`** solta o lugar de quem não voltou e abre a próxima noite. Depois da terceira, fecha o ciclo: cota paga abre o ciclo seguinte, cota não paga volta ao ciclo 1, noite 1.
- **`match_started`** recomeça a noite em que o grupo estava: uma partida pode ter acabado no meio dela.

| Membro do `EconomyManager` | Contrato |
| --- | --- |
| `balance`, `quota`, `quota_covered()`, `inspection_fee()`, `rescue_cost()` | Saldo e preços do ciclo. `quota_covered()` é o `paid` de `quota_updated`: quanto da cota o saldo cobre, já separada a taxa |
| `sale_value(book, torn = -1)`, `tear_cost(book, torn)` | Quanto o livro rende, e quanto a venda perde se o grupo guardar a página daquela posição |
| `page_values(book)`, `synergy_of(book)` | As duas partes da conta, para a Balança mostrar |
| `sell_book(book, torn = -1)`, `sell_loot(coins)`, `pay_rescue()` | Mexem no saldo; a venda do livro também guarda a página arrancada |
| `pages`, `equipped`, `equip_page(id)`, `equip_next_pages()` | Cargas por noite de cada página guardada, e as que vão na próxima noite. `equip_next_pages()` passa para a escolha seguinte, com todas as que cabem, e percorre todas |
| `broom_id` | A vassoura do grupo, pelo `id` do `BroomData`. Começa em `&"apprentice_broom"` |
| `BROOMS`, `broom()`, `buy_broom(model)` | Os quatro modelos do GDD §3.2, do pior ao melhor; o que o grupo tem; e a compra, que devolve `false` sem moedas ou quando o modelo não é melhor |
| `cosmetics_unlocked`, `unlock_cosmetic(id)`, `has_cosmetic(peça)`, `buy_cosmetic(peça)` | Chapéus e barbas comprados ou conquistados. Os que já vêm com o mago (§4.3) não aparecem na lista, mas `has_cosmetic` os conta. A compra devolve `false` sem moedas, para o que o grupo já tem e para o que é conquista |
| `cosmetics_equipped`, `equip_cosmetic(slot, id)` | O que o mago do host usa em `&"hat"` e `&"beard"`; o que os outros usam está no `Wardrobe` (§7.11). Um `id` vazio tira a peça, e `slot` que não está ali usa o que vem com o mago |
| `looks_of_guests`, `keep_look(person, look)` | Só no host: o mesmo de cada convidado, pela identidade estável dele (§7). Vai para o save (§8). Quem volta a usar só o que veio com o mago sai da lista |
| `progress_changed()` | Algo que o save guarda mudou. Quem criar um campo novo do save emite este sinal ao mudá-lo |

`book` é um `Array[SpellData]` na ordem em que o grupo transcreveu.

### 5.4 `SaveManager` (M2.2)

Ninguém precisa chamar nada: ele carrega quando o jogo abre e salva quando algo muda.
É irmão dos outros managers e os acha pelo caminho `../`, como na §5.3.
O formato e a troca dos arquivos ficam em `SaveFile` (`autoload/save_file.gd`), e as regras do arquivo na §8.

| Membro | Contrato |
| --- | --- |
| `path: String` | O arquivo. Quem o define antes do `_ready` escolhe outro, como fazem os testes |
| `save_loaded(version)` | Um save foi lido, do arquivo ou do backup |
| `save_written()` | O arquivo no disco tem o progresso de agora |
| `save_recovered(from_backup)` | O arquivo não pôde ser lido: `true` se o backup foi aberto, `false` se o grupo começou do zero |

- **Quando salva:** no fim do quadro em que `progress_changed` ou `night_started` saiu, e ao fechar o jogo. No fim do quadro porque o ciclo fecha em dois passos, e um arquivo do meio deles perderia as moedas e o ciclo que elas pagaram. Abrir o jogo não grava nada.
- **Quando lê:** ao abrir o jogo, ao sair da sala de outra pessoa e ao abrir uma sala, porque outra cópia do jogo no mesmo PC pode ter jogado. Se o arquivo estragou com o jogo aberto, vale o que o jogo já tinha.
- **Convidado:** entre `&"connected"` e a saída nada é gravado, embora os managers dele tenham os valores do host (`share_goods` e `share_night`, §5.3). Ao sair, o progresso dele volta do arquivo.
- **Disco recusou:** o jogo segue, o log registra o erro e uma nova tentativa sai a cada 2 s.
- **Testes e demos:** com um script de `SceneTree` no lugar do jogo, o autoload fica parado, para não mexer no save de quem roda os testes. Quem testa o save põe um `SaveManagerNode` com `path` próprio (`tests/save_check.gd`).

### 5.5 `NoiseSystem` (M3.6)

Quem faz barulho chama `emit_noise(origin, radius, source_tag)`, e todo `noise_listeners` dentro do raio ouve na mesma hora.
Só o host tem ouvintes: no computador de um convidado a chamada não faz nada.

| Membro | Contrato |
| --- | --- |
| `emit_noise(origin: Vector3, radius: float, source_tag: StringName)` | Raio 0 é silêncio |
| `noise_emitted(origin, radius, source_tag)` | Sai a cada ruído, mesmo sem ninguém por perto |
| `hear_noise(origin: Vector3, loudness: float, source_tag: StringName)` | O que todo ouvinte tem. `loudness` cai em linha reta, de 1 na fonte a 0 no raio, e do raio em diante ninguém ouve |

| Ruído | Raio | `source_tag` | De onde vem o número |
| --- | --- | --- | --- |
| Buzina Arcana | 25 m | `&"horn"` | `NoiseData.horn_m` |
| Isca, a cada grito | 15 m | `&"bait"` | `NoiseData.bait_m` |
| Cópia no altar, a cada 0,5 s | 10 m | `&"copying"` | `NoiseData.copying_m` |
| Mago correndo no chão, a cada 0,5 s | 6 m | `&"sprint"` | `NoiseData.sprint_m`, acima de `sprint_from_mps` |
| Item que quebra, é usado ou bate a gaveta | §7.10 | o `id` do item | `ItemData` |
| Magia lançada | §7.9 | o `id` da magia | `SpellData.noise_radius` |

- **A Isca não tem raio no GDD:** os 15 m são hipótese, os mesmos de algo que quebra.
- **Correr é pela velocidade:** o `SprintNoise` (`scenes/player/sprint_noise.gd`) olha no host quem passa de 6,7 m/s com os pés no chão, sem mensagem nova.
  Andar depressa não chega lá, e correr com um item leve na mão passa.
- **Parede não abafa** o som.

`tests/noise_check.gd` mede o alcance, a queda com a distância e as fontes, menos as magias, que estão no `tests/enemy_sync_check.gd`.

---

