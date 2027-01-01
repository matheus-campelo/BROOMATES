## 7. Rede, Autoridade e RPCs

Modelo: **host-autoridade** (GDD §8), 2–4 jogadores, sem servidor dedicado, sem host migration no MVP. Um host sozinho abre a mesma partida para o Treino Livre (§12.1).

| Entidade | Autoridade | Clientes |
| --- | --- | --- |
| Vassoura, guincho, Grimório, Contrato, loot, acessórios soltos | Host simula física | Interpolam transform; enviam só input/intenção |
| Mago do próprio jogador | Cliente prediz locomoção; host valida posição final | Interpolam os outros magos |
| Inimigos, armadilhas (§7.13), placas e gangorra (§7.14), Sombra de Fenda, timer da noite | Host | Interpolam / exibem |
| Economia, cota, apuração, upgrades | Host decide; resultado replicado | Exibem; nunca calculam saldo localmente |
| Seed da ilha, modificador de rota | Host sorteia e envia o inteiro | Geram localmente (determinístico, BFS, §7.12) |

Regras de RPC:

- Cliente **nunca** chama RPC que altere estado do mundo diretamente: envia intenção (`request_*`, ex.: `request_hands`, `request_act`, `request_cast(spell, aim)`) e o host valida distância, posse, cooldown e fase da noite antes de executar e replicar o resultado (`*_applied` / sincronização de propriedade).
- Todo RPC novo entra nesta seção no mesmo PR: nome, direção (cliente→host ou host→todos), parâmetros tipados e validação do host.
- RPCs do `NetworkManager` (só o host pode chamar; confiáveis, menos a `close_room`); as dos magos estão na §7.2, as da vassoura na §7.3, as da voz na §7.4, as das caixas na §7.5, as da queda na §7.6, as do Grimório na §7.7, as das magias na §7.9, as da venda e da oficina na §7.10, as da rota e do espelho na §7.11, as das armadilhas na §7.13, as das placas e da gangorra na §7.14 e as da noite e da tempestade na §5.3:

  | RPC | Direção | Parâmetros | Quando |
  | --- | --- | --- | --- |
  | `sync_room` | host→cliente | `new_seed: int`, `peers: PackedInt32Array` (`peer_id` em cada um dos 4 lugares, 0 = ninguém conectado ali), `people: PackedStringArray` (identidade estável do dono de cada lugar, vazia = livre), `starts: bool` (a partida começou) | A cada entrada, saída ou volta, quando a partida começa e quando uma noite acaba, para todos os clientes |
  | `refuse_join` | host→cliente | `reason: StringName` (um dos `last_error`) | Sala cheia, logo antes de o host desligar aquele cliente |
  | `close_room` | host→cliente, `unreliable_ordered` | nenhum | O host fecha a sala ou o jogo (§7.1) |

- Input de voo/assento trafega como estado contínuo amostrado (não como evento por tecla), com o turbo e o freio, que são segurados; os outros verbos (guincho, escudo, isca, buzina) e a troca de assento trafegam como intenção discreta.
- Transporte atrás de interface única no `NetworkManager`: ENet (dev LAN) e Steam P2P/relay (externo, obrigatório antes de playtest externo). Código de gameplay nunca referencia o transporte diretamente. A interface é `autoload/network_transport.gd` (`NetworkTransport`); a do ENet é `autoload/enet_transport.gd`, porta UDP 7777. A da Steam é `autoload/steam_transport.gd` (M1.6).
- **Decisões do spike M1.0 (24/12/2026):** transporte Steam pelo GodotSteam, voz pelo two-voip e interpolação manual da vassoura, sem netfox. Motivos, versões e licenças em `docs/DEPENDENCIES.md`; protótipo descartável em `tools/m1_0_spike/`; contratos e números na §7.1. O M1.3, o M1.5 e o M1.6 integram a decisão, não a descobrem.
- **Identidade estável (M1.7):** `peer_id` muda a cada conexão e não identifica ninguém. Quem é cada um vem de `NetworkManager.person_of(peer_id)`, igual em todas as sessões:

  | Transporte | Identidade | De onde vem |
  | --- | --- | --- |
  | Steam | SteamID64 em decimal, 17 algarismos | Da própria conexão da Steam |
  | ENet | SHA-256 da credencial, 64 caracteres hexadecimais | A credencial é o SHA-256, também em hexadecimal, de `"<chave> <número>"` (`LocalIdentity`). A chave são 32 bytes sorteados na primeira vez e guardados em hexadecimal em `user://identity.key`. O número separa cópias do jogo abertas no mesmo PC: é a primeira porta TCP livre a partir da 7790 em `127.0.0.1`, contada do zero e segurada enquanto o jogo está aberto |

  A credencial vai só para o host, e os outros clientes recebem só a identidade: quem visse a credencial de alguém entraria no lugar dele. No ENet ela viaja sem cifra, o que basta para dev em LAN.
- **Antes de entrar, a porta (M1.7):** `RoomDoor` usa a autenticação do `SceneMultiplayer`, que acontece antes de qualquer RPC, porque versões diferentes podem não ter as mesmas. O cliente manda `{"version": String, "credential": String}` em JSON UTF-8, com a credencial vazia na Steam. Com a mesma `application/config/version`, o host o deixa entrar. Com outra, responde `{"version": String}` com a dele e desliga, e o menu mostra as duas. **Esse formato nunca muda:** é a única conversa que duas versões precisam entender. Quem já está na sala não vê quem foi recusado.
- Convite Steam (overlay/amigos) é o fluxo de "jogar com amigos"; IP/código é só dev/pré-Steam.
- **Orçamento de rede medido, não presumido:** valores do spike M1.0 na §7.1; o gate M1 registra ali os de rede real. Os limiares de aprovação vivem em `docs/PROGRESS.md` (fonte única).
- **Desconexão de cliente (M1.7):** durante a partida o lugar continua dele até o fim da noite, e só a mesma identidade entra nele. Quando a noite acaba (M2.1), o lugar e o assento de quem não voltou ficam livres, e ele ainda pode entrar como qualquer outro. Quem estava a bordo fica "ausente" no assento (§7.2). O jogo de quem caiu oferece "Voltar para a sala".
- **Desconexão do host (M1.7):** encerra a sessão para todos, sem migração de host no MVP. Os clientes leem "O anfitrião fechou a sala." se ele saiu e "A conexão com o anfitrião caiu." se ele sumiu.

### 7.1 Contratos e números do spike M1.0

Contratos que saem das medidas:

- **Vassoura nos clientes (M1.3):** o host manda posição, rotação e velocidade a 30 Hz por RPC `unreliable`. O cliente descarta o que chega fora de ordem e desenha 100 ms atrás do pacote que chegou com menos atraso, não do relógio do host: na tela, a vassoura fica o atraso da rede mais 100 ms no passado. Sem pacote novo, extrapola pela velocidade por no máximo 250 ms. Se a rota ficar mais lenta que o pacote menos atrasado lembrado (troca de relay, Wi-Fi ocupado), o cliente percebe porque o buffer esvazia e recua o relógio de exibição até voltar a interpolar, em vez de extrapolar e corrigir a cada pacote até a lembrança apagar; enquanto extrapola, a rotação continua girando pela velocidade angular dos dois últimos pacotes, sem degrau na taxa de pacotes.
- **Passageiro (M1.3):** nos clientes o mago sentado fica preso pela transformação **local**, como filho do marcador do assento, e por construção não sai dele. Copiar a posição global em `_physics_process` deixa o mago até 0,31 m fora do assento (medido).
- **Voz (M1.5):** deve ir direto de um jogador para o outro, nunca repassada pelo host fora da LAN de dev: um salto coube no limite, dois não. No two-voip: `audio_buffer_lag_time_target` 0,06 e `lead_time` 0. O som vai por `unreliable`; os pacotes de controle, início e fim da frase, vão por `reliable`. O início e o primeiro som vão também repetidos em `unreliable` junto dos três pacotes seguintes, e quem ouve ignora o início repetido; sem isso, perder um deles atrasa ou cala a frase inteira. Um som que o Opus não consegue ler encerra a frase daquele jogador no primeiro pacote ruim: nada mais dele é decodificado até o início da frase seguinte, e o aviso sai uma vez por jogador.
- **Nunca `unreliable_ordered`:** o `SteamMultiplayerPeer` do GodotSteam envia esse modo como confiável (lido no código-fonte, não medido), e um pacote perdido segura os seguintes. Estado contínuo e som da voz usam `unreliable`. A única exceção é a despedida do host (`close_room`), que na Steam precisa mesmo chegar.
- **ENet (M1.1, M1.7):** as duas pontas chamam `throttle_configure(1, 32, 0)` e `set_timeout(0, 5000, 5000)` em cada conexão. Sem o primeiro o ENet descarta por conta própria pacotes `unreliable` quando o atraso varia; sem o segundo ele espera até 30 s por quem sumiu.
- **Quem some sem avisar (M1.7, medido matando o processo):** as duas pontas percebem em 5 a 11 s, mesmo com 250 ms de RTT e 5 % de perda e mesmo que o jogo tenha travado logo depois de entrar. O limite do ENet é 5 s, mas ele só confere quando reenvia algo. Com os tempos de fábrica passava de 28 s.
- **Abrir a arena (M1.2):** a rede só anda entre um quadro e outro, e um quadro de 5 s derruba a conexão. Por isso o `Curtain` carrega as partes da `online_world.tscn` e os módulos da ilha uma a uma, com quadros no meio, antes de trocar de cena. Com quatro jogos no mesmo PC, lento de propósito e sem desenhar, a arena num só quadro levava de 5,9 a 7,4 s e os três convidados caíam; em partes, o quadro mais longo ficou entre 2,9 e 3,3 s e ninguém caiu (medido em quatro repetições de cada). Montar a arena ainda era um quadro só, que na cópia Windows exportada (RTX 3070, janela 1604×929) durava 3,8 s sem cache de shaders e de 1,5 a 1,7 s com cache. Por isso o `Curtain` também monta um módulo da ilha por quadro, desenha cada um atrás da cortina e só então troca de cena; o quadro mais longo caiu para 1,4 s sem cache e 1,0 s com cache, e a entrada leva 6,1 s e 3,7 s (dois a três registros de cada).
- **Quem volta antes de o host perceber a queda (M1.7):** no ENet o host corta a conexão velha no mesmo quadro em que o jogador entra. Esperando a confirmação do jogo morto, ela durava mais 4,8 a 6,7 s (medido). Na Steam o jogador só entra depois que a conexão velha acaba, porque a biblioteca da Valve segura a chamada nova até lá, sem avisar o jogo. Ela desiste de quem sumiu em 10 s: quem ligou de novo 3 s depois de cair esperou mais 8,2 s (medido pelo relay, com sessões anônimas).
- **O host se despede (M1.7):** ao fechar a sala ou o jogo, o host manda `close_room` cinco vezes em 50 ms e larga as conexões calado, porque o aviso do próprio ENet apaga no cliente o que chegou junto. Em 40 saídas com 150 ms e 2 % ou 250 ms e 5 %, nenhum cliente levou mais de 0,2 s para voltar ao menu; antes, alguns passavam de 30 s. Na Steam a mensagem vai uma vez só, e o host espera 100 ms antes de fechar (não provado com contas reais).
- **Host sem rede (M1.7):** quando o computador do host fica sem rede nenhuma, o ENet fecha a sala na hora, sem volta. O host lê "Este computador ficou sem rede.".
- **Endereço onde ninguém responde (M1.1):** o ENet sozinho leva cerca de 31 s para desistir; o `NetworkManager` desiste em 6 s. Na Steam ele espera 15 s, porque a primeira conexão também procura o relay mais próximo (`join_timeout_sec` de cada transporte).
- **Steam (M1.6):** o endereço da sala é o SteamID64 do host, sem lobby da Steam. O convite (`inviteUserToGame`) e o "Entrar no jogo" da lista de amigos (chave `connect` do rich presence, só enquanto há sala) levam o mesmo endereço. Convite para a sala em que o jogador já está é ignorado, senão o host que o aceitasse fecharia a própria sala.
- **Quem pode entrar (M1.6):** a sala não tem senha. Quem tem o jogo e sabe o SteamID64 do host, que é público, consegue pedir para entrar mesmo sem convite.
- **Só pelo relay (M1.6):** a conexão direta (ICE) fica desligada. Ninguém abre porta e nenhum jogador descobre o IP do outro; o preço é o caminho passar sempre por um servidor da Valve (lido na documentação da Valve; medir com contas reais).
- **De cliente para cliente, direto (M1.6):** na Steam o host não repassa nada entre clientes. O `sync_room` diz a cada um o SteamID64 dos outros, e o de menor `peer_id` liga para o outro, também só pelo relay. Só um liga: com os dois ligando ao mesmo tempo, o GodotSteam pode fechar a conexão que a Steam acabou de juntar. Ligação que cai, ou que a Steam recusa, é refeita depois de 1 s, enquanto os dois estiverem na sala sem ligação entre eles: a Steam só aceita uma por par e recusa a segunda (lido no código da Valve).
- **Só quem está na sala (M1.6):** o jogo de cada cliente atende quem ligar, porque o GodotSteam aceita qualquer um e deixa quem liga escolher o `peer_id`. Por isso cada cliente confere, assim que a conexão abre, se o SteamID64, que vem da Steam, é o que o host deu para aquele `peer_id`, e desliga se não for. Quem sai da sala também é desligado.
- **RPC de cliente para cliente (M1.6):** a conexão entre dois clientes abre um pouco depois de eles se verem na sala e pode cair sozinha. Antes de enviar, confira `multiplayer.get_peers()`. No ENet, o Godot continua repassando pelo host.
- **Conexões no registro (M1.8):** `SteamRouteLog` (`autoload/steam_route_log.gd`) escreve no log do jogo uma linha quando cada conexão da Steam abre, outra a cada 10 s e outra quando ela acaba: se passa pelo relay, por qual, o ping, quanto do que foi enviado chega e o motivo do fim. A tela não mostra nada disso. É dali que o teste com amigos ([`TESTE_COM_AMIGOS.md`](../TESTE_COM_AMIGOS.md)) tira os números do gate M1.
- **A Steam começa com o jogo (M1.6):** o `project.godot` a inicia antes de a janela abrir, senão o overlay não aparece (documentação da Valve, não medido). Quem abre a Steam depois do jogo precisa reiniciar o jogo, e o menu diz isso.

Medido em 24/12/2026 com 1 host e 3 clientes no mesmo PC Linux, atraso, variação e perda simulados (`tc netem`), vassoura de produção em 67 m de voo reto a até 8,8 m/s. As faixas cobrem todas as execuções com os ajustes acima:

| Medida | 150 ms ±20, perda 2 % | 250 ms ±20, perda 5 % | Limite |
| --- | --- | --- | --- |
| Maior correção da vassoura em um quadro, interpolação manual | **até 0,014 m** | **até 0,014 m** | 0,5 m |
| Idem, netfox | 0,15 a 0,28 m | 0,20 a 0,38 m | 0,5 m |
| Idem, sem suavização (controle) | 0,42 a 0,66 m | 0,43 a 0,99 m | 0,5 m |
| Maior congelamento: manual / netfox / sem suavização | 0 / 83 / 83 ms | 0 / 84 / 133 ms | - |
| Atraso da vassoura na tela (mediana): manual / netfox | 166 a 179 / 102 a 114 ms | 217 a 229 / 159 a 166 ms | - |
| RTT medido no jogo, p50 / p95 | 167 / 183 ms | 267 / 283 ms | gate: relay real |
| Perda medida no jogo | 0,9 a 2,8 % | 3,5 a 7,5 % | gate: relay real |
| Upload do host com os 4 falando e a voz passando por ele (teto) | 494 kbit/s, 658 pacotes/s | 487 kbit/s, 648 pacotes/s | - |
| Upload do host, sem voz | 191 kbit/s, 214 pacotes/s | não medido | - |

Voz da entrada do microfone à saída do alto-falante, em dispositivos virtuais, por ENet com 150 ms ±20 de RTT (limite: 300 ms). "Um salto" é um cliente falando para o host, a mesma distância de rede de uma ligação direta:

| Caso | Resultado |
| --- | --- |
| Um salto, perda 2 % | 214 a 255 ms em 21 gravações, nenhuma cortada |
| Um salto, perda 8 % | 209 a 276 ms em 25 gravações, nenhuma cortada |
| Dois saltos, cliente a cliente pelo host, perda 2 % e 8 % | 296 a 359 ms em 15 gravações: estoura o limite |
| Um salto, two-voip com valores de fábrica | cerca de 900 ms |
| Volume a 2 / 10 / 25 m (`unit_size` 6, `max_distance` 40) | -19 / -28 / -42 dB |
| Palavras reconhecidas por transcrição automática a 2 / 10 / 25 m | 91 a 94 / 88 / 88 %; com a voz desligada, 0 |

Relay da Steam com o app de testes 480, medido em 24/12/2026 entre duas máquinas do GitHub, com sessões anônimas, conexão direta desligada e 60 s de tráfego (em cada sentido, 240 mensagens de 64 bytes por segundo: 210 numeradas e 30 ecos que medem o RTT):

| Medida | Resultado |
| --- | --- |
| Caminho informado pela Steam | relay nas duas pontas, o mesmo `iad` (Estados Unidos) |
| Controle: só os relays da Valve bloqueados | entra na Steam, mas as pontas não se conectam |
| RTT medido no jogo, p50 / p95 | 14 / 14 ms; o ping informado pela Steam é 2 ms |
| Perda | 0 em 12.600 mensagens numeradas por sentido |
| Upload de cada ponta, informado pela Steam | 163 kbit/s para 123 kbit/s de dados: cerca de 21 bytes a mais por mensagem |

O atraso e a perda daqui não servem de estimativa para o Brasil: as duas máquinas estavam ao lado do mesmo relay.

O que continua **não provado**:

- **Fora deste protótipo:** voz direta entre dois clientes e two-voip no transporte Steam do jogo (M1.6; a §7.4 mede o two-voip pelo relay, com o ENet por dentro). A sonda do relay usa o GodotSteam Server 4.13 com sockets crus, não o GodotSteam 4.24 escolhido nem o `SteamMultiplayerPeer` dele (M1.6).
- **Sem app id próprio:** convite e overlay com o nome do jogo e que abram o jogo fechado, e distribuição pela Steam. O app 480 é compartilhado por todos os desenvolvedores: por isso o jogo ignora, sem avisar, convite que não traga um SteamID64.
- **Sem contas Steam conectadas (fica para o teste com amigos, com a build do M1.8):** convite entre amigos, "Entrar no jogo" e `SteamMultiplayerPeer` de ponta a ponta, com o relay em todas as ligações, incluindo entre dois clientes. Os testes do CI usam um transporte falso por ENet no lugar da Steam.
- **Sem casas e pessoas reais (gate M1):** NAT de casa, NAT simétrico, atraso entre cidades do Brasil, voz julgada de ouvido, microfones, fones e placas de som reais.

### 7.2 Magos em rede (M1.2)

Cena `scenes/main/online_world.tscn`, nó `WizardCrew` (`scenes/player/wizard_crew.gd`).
Cada computador tem um `WizardPlayer`, o do próprio jogador, e um `RemoteWizard` para cada um dos outros.

| RPC (`WizardCrew`) | Direção e modo | Parâmetros | Quando | Validação |
| --- | --- | --- | --- | --- |
| `request_enter` | cliente→host, `reliable` | nenhum | A arena do cliente terminou de carregar | Quem está na sala, uma vez só. Antes disso o host não manda nada para ele |
| `request_move` | cliente→host, `unreliable`, 30 Hz | `move: PackedByteArray` (`BodySnapshot`, 34 bytes, dois deles de `flags`) | Sempre | Vale só para o mago de quem enviou. Tamanho errado, número inválido e pacote atrasado são ignorados; o resto passa pelo `MovementReferee` |
| `share_moves` | host→cliente, `unreliable`, 30 Hz | `moves: Dictionary[int, PackedByteArray]` (`peer_id` → `BodySnapshot`) | Sempre, sem o mago de quem recebe | Só o host pode chamar |
| `place_wizard` | host→cliente, `reliable` | `teleports: int`, `position: Vector3`, `reason: BodySnapshot.Move` | O host o levou de volta para a vassoura (§7.6), ou ele disse estar onde não podia | Só o host pode chamar |

- **Vai o lugar, nunca a tecla:** o próprio mago anda na hora e o cliente conta ao host onde ele ficou. O código de rede não lê o `PlayerInput`: uma tecla só aparece na primeira leitura de cada quadro (PR #21), e quem lesse de novo a perderia.
- **O que o host aceita:** até 12 m/s, somados por no máximo 1 s sem notícias; queda não conta, e uma recusa não renova a soma. Lugar dentro de `world_static` é recusado. Quem é recusado volta para o último lugar aceito.
- **O que isso não impede:** um jogo adulterado ainda anda a 12 m/s ou pula 12 m depois de 1 s parado. Só o mago dele muda de lugar.
- **Voltar do abismo:** só o host devolve um mago, o de um cliente inclusive (§7.6). `teleports` sobe a cada devolução, e o que o cliente mandou antes de saber dela não vale mais.
- **O motivo viaja junto:** o último byte do `BodySnapshot` é o `BodySnapshot.Move` (§12) da última mudança, ao lado de `teleports`, para o cliente só tocar o abismo no que caiu. Vale para magos, vassoura e caixas.
- **Sem fôlego (M2.9):** `Flag.WINDED` do `BodySnapshot` diz que a estamina está abaixo de 35 %. Cada computador toca a ofegância do mago no lugar dele, a pé ou a bordo.
- **O mago dos outros:** aparece 100 ms atrás, com as regras da §7.1 (`SnapshotBuffer`), e pula para onde o host o colocou, sem deslizar. É sólido para quem anda contra ele, mas deixa de ser enquanto está dentro do mago local, para nunca o empurrar.
- **Quem cai a bordo (M1.7):** o mago dorme no assento, no grupo `asleep` e com "(ausente)" no nome, e não obedece a ninguém. Quando o jogador volta, com outro `peer_id`, o mesmo mago acorda e passa a ser o dele. Se a noite acabar antes, o mago some (M2.1).
- **Quem cai a pé:** o mago some e a caixa que ele segurava fica ali. Quem volta nasce no ponto do lugar dele na sala.
- **O que ele ergue para ler (M2.4):** os bits 7 e 8 de `flags` são a `RaisedPage.Page` do mago (`NONE`, `BOOK`, `CONTRACT`), acima dos `Flag`. Os outros veem o livro abrir ou a folha desenrolar nas mãos dele.
- **Relógio do emissor:** o carimbo sobe um passo igual por tick de física e nunca passa do relógio real. Ao carregar a arena o Godot roda 8 ticks num quadro só; um carimbo 130 ms adiantado apagaria os 100 ms de folga de quem recebe.
- **Ainda não é do host:** o chapéu e a barba que caem são só desenho na tela dos outros, e cada um pega de volta os seus. Passam ao host junto com os itens (tabela acima).

### 7.3 Vassoura em rede (M1.3)

Nó `BroomSync` (`scenes/vehicles/broom_sync.gd`) em `online_world.tscn`, depois do `WizardCrew` e da vassoura.
Só o host simula a vassoura, o escudo, a isca, o guincho e o Modo Guindaste. Nos clientes os corpos ficam congelados e o `BodyMirror` (`autoload/body_mirror.gd`) os move pelas regras da §7.1.
A `linear_velocity` deles é a do host em qualquer ponto do tick, então câmera, assentos e efeitos a leem sem depender da ordem.
Mova esses corpos só pelo `BodyMirror`: mudar a posição por fora soma esse movimento à velocidade lida.

| RPC (`BroomSync`) | Direção e modo | Parâmetros | Quando | Validação |
| --- | --- | --- | --- | --- |
| `request_act` | qualquer jogador→host, o host inclusive, `reliable` | `act: SeatController.Act` (`BOARD`, `LEAVE`, `SWAP`, `VERB`, `WINCH`, `CRANE`, `HORN`, `FLIGHT`), `aim: Vector3` (para onde a câmera olha) | O jogador embarca, desembarca, pede troca ou usa um verbo do assento | Vale só para o mago de quem enviou, que não pode estar tombado nem escorregando. O `BroomReferee` confere distância (4,7 m, com folga para o atraso), âncora, mãos vazias (ajudar a carregar também as ocupa), assento livre, verbo do assento e recarga |
| `request_fly` | cliente→host, `unreliable`, 30 Hz | `tick: int`, `axes: Vector2` (guinada, altitude), `turbo: bool`, `brake: bool` | Enquanto está sentado | Pacote atrasado e número inválido são ignorados; os eixos são limitados a ±1. O assento decide o que vale. Depois de 0,5 s sem notícia, os controles soltam |
| `refuse` | host→quem pediu, `reliable` | `reason: StringName` | O pedido não pode ser atendido | Só o host pode chamar; o HUD mostra o motivo |
| `share_crew` | host→cliente, `reliable` | `seats: PackedInt32Array` (de quem é o mago em cada assento, pelo lugar na sala, de 0 a 3; -1 = livre), `wanted: PackedInt32Array` (assento que cada um pediu, -1 = nenhum), `flight: BroomData.Flight` (§4.4) | A cada mudança e quando alguém entra na arena | Só o host pode chamar |
| `share_broom` | host→cliente, `unreliable`, 30 Hz | `broom: PackedByteArray` (`BodySnapshot`), `gauges: PackedByteArray` (carga do turbo, carga do escudo, quantas vezes a buzina tocou, de 0 a 255 em círculo, e, nos voos de puxar da §4.4, dois bytes por assento com a mão dele), `bait: PackedByteArray` (`BodySnapshot`, vazio sem isca), `hook: PackedByteArray` (`BodySnapshot`, com o `Winch.State` em `flags`; vai também com o gancho recolhido) | Sempre | Só o host pode chamar |
| `show_hit` | host→cliente, `reliable` | `speed: float`, `hit: Hit` (`WOBBLE`, `BLOCKED`, `HARD_LANDING`, `CARGO_LOST`, `CARGO_HELD`) | A vassoura bateu, e o que isso fez com a carga do cesto | Só o host pode chamar |

O `WizardCrew` ganhou duas, porque é o host que derruba quem está a bordo: `tumble_wizard(impulse: Vector3, duration: float)` e `knock_cosmetic(slot: StringName, velocity: Vector3)`, do host para o dono do mago, `reliable`.

- **Tamanho do grupo:** os assentos seguem o número de jogadores na sala, contando quem está ausente a bordo. Com um só, é o assento do Treino Livre, que faz tudo e não tem com quem trocar. Com a vassoura no ar a mudança espera o pouso.
- **Assento:** cada um pega o primeiro livre, na ordem em que embarca. O mago sentado é preso ao assento em cada computador; o lugar que ele manda por `request_move` não conta enquanto está a bordo.
- **Troca de assento:** pedir leva na hora para o próximo assento se ele estiver livre ou com alguém ausente. Ocupado, quem está nele tem 5 s para aceitar apertando a mesma tecla: ninguém perde o controle sem querer. Pedir de novo passa para o assento seguinte, e qualquer mudança na tripulação cancela os pedidos.
- **Fora do assento:** quem troca escorrega por no máximo 1,8 s, puxado por um ímã que fica mais forte e jogado pelas freadas e batidas da vassoura. Enquanto isso o assento dele não obedece a ninguém, e quem ele atropela também sai do lugar por um instante.
- **Escudo:** fica erguido 2,5 s e absorve uma batida de frente (até 53° para cada lado do nariz); recarrega em 5 s. De lado, por trás e no pouso ele não ajuda.
- **Isca:** uma galinha de corda que pula e grita por 8 s, uma por vez. Cada grito é um ruído de 15 m (§5.5). A layer dela é nenhuma e a mask é só `world_static`.
- **Quem cai da sala** continua no assento, sem comandar nada (§7.2), e os outros seguem voando. Se só sobrarem ausentes a bordo, a vassoura desce como se estivesse vazia e ancora onde parar, mesmo atravessada sobre um objeto. Quando a noite acaba, o `BroomSync` do host solta o assento deles (M2.1).
- **Guincho:** é do assento 2 na dupla (que também freia no Ctrl), do 3 no trio e do 4 no quarteto. O host mira com a câmera de quem pediu e com os olhos do mago dele.
- **Modo Guindaste:** é de quem dirige. O estado viaja no bit `Flag.CRANE` do `BodySnapshot` da vassoura.
- **Buzina Arcana:** é do piloto no layout de quatro assentos, e de quem vai na frente nos voos 2 e 3 da dupla (§4.4). Os outros recebem uma recusa que explica. É um ruído de 25 m (§5.5).
- **Segurar carga escorregando:** uma batida em voo a partir de `BroomData.cargo_spill_speed` (6 m/s) derruba o que está no cesto, a menos que alguém esteja fora do assento naquele instante, trocando de lugar: esse segura tudo.

Correção da vassoura medida em 24/12/2026 com `tests/broom_sync_check.gd`, em dois jogos no mesmo PC Linux com atraso, variação e perda simulados (`tc netem`), até 8,7 m/s, o pior de seis execuções de cada caso ou mais. O limite do gate é 0,5 m:

| Maior correção em um tick | Mesmo PC | 150 ms ±20, perda 2 % | 250 ms ±20, perda 5 % |
| --- | --- | --- | --- |
| Reta com turbo | 0,003 m | 0,012 m | 0,009 m |
| Curva com turbo | 0,004 m | 0,014 m | 0,014 m |
| Freada | 0,004 m | 0,006 m | 0,006 m |
| Mago fora do assento | 0 | 0 | 0 |

### 7.4 Voz por proximidade (M1.5) e na sala (M2.21)

Autoload `Voice` (`ProximityVoice`, cena `scenes/voice/proximity_voice.tscn`), um só para a sala e a partida.
Fica fora das cenas porque trocar de cena fecharia o microfone, e porque o RPC precisa do mesmo caminho em quem já entrou na arena e em quem ainda está na sala.
Cada computador tem um `VoiceMicrophone`, o do próprio jogador, e um `WizardVoice` para cada um dos outros jogadores da sala.
O microfone abre ao entrar numa sala e fecha ao sair dela.
O áudio é o do two-voip v7.0.2 com os ajustes da §7.1: Opus mono a 48 kHz, quadros de 20 ms e 12 kbit/s.

| RPC (`ProximityVoice`) | Direção e modo | Parâmetros | Quando | Validação |
| --- | --- | --- | --- | --- |
| `hear_sound` | jogador→jogador, `unreliable` | `packet: PackedByteArray` | Cada 20 ms de fala. Os três pacotes depois do primeiro som levam junto uma cópia do início da frase e do primeiro som | Só toca na voz de quem enviou, e só se ele está na sala. Pacote acima de 1.000 bytes é ignorado |
| `hear_control` | jogador→jogador, `reliable` | `packet: PackedByteArray` | A frase começa, pula um silêncio ou termina | A mesma do som, e o tipo de cada campo. O início só vale com o formato de áudio deste jogo. Repetido é ignorado |
| `request_start` | jogador→jogador, `reliable` | nenhum | Dez sons seguidos chegaram sem o início da frase: quem ouve acabou de entrar | Quem está na sala |

- **Exceção à host-autoridade:** a voz não muda o mundo, então vai de cada jogador para cada um dos outros, sem o host decidir nada. Quem escolhe o caminho é o transporte: no ENet, o Godot repassa pelo host o que vai de um cliente a outro.
- **Na Steam a voz entre dois clientes vai direto (M1.6)**, como o resto do que um cliente manda a outro (§7.1), porque repassada pelo host ela estoura os 300 ms. O atraso desse caminho direto ainda não foi medido.
- **Na sala:** todos soam como a 2,2 m e bem à frente, sem distância nem lado. É a distância entre dois vizinhos no começo da partida, então o volume não salta na passagem. Quem ainda não tem mago na arena é ouvido assim também.
- **Na partida:** o `ArenaVoice` (`scenes/voice/arena_voice.tscn`, em `scenes/main/online_world.tscn`) põe cada voz no mago dela, e cuida do abismo e do painel. O painel e o do orelhão (§12.1) são `SidePanel` (`scenes/main/side_panel.gd`): escolhas num canto da tela, com a partida correndo atrás e os controles do mago quietos.
- **Distância:** é a dos dois magos, não a da câmera, que fica metros atrás. A direção é a de quem fala na tela. `unit_size` 6 e `max_distance` 40, no bus `Voice`: a partir de 40 m, silêncio.
- **Abismo:** o microfone fecha quando o mago está em `GreyboxArena.is_in_abyss` (§7.6) e reabre quando o host o devolve. Quem ouve também cala na hora a voz desse mago (`WizardVoice.cut`), para o som que ainda vinha a caminho não passar. A bordo da vassoura ninguém está caindo, por mais baixo que ela voe.
- **Eco:** a voz toca no bus do lugar de quem fala (`AcousticZone.voice_bus_at`, §5.2). O `WizardVoice` não olha áreas (`area_mask` 0), porque o nó dele não fica onde o mago está.
- **Porta fechada:** com a porta das placas fechada e só um dos dois magos no escritório, a voz toca no bus `VoiceMuffled`, que corta os agudos, no lugar do eco (`WeightPlateDoor.stands_between`). Ela volta ao normal assim que a folha sai do chão. A `PowerDoor` não entra na conta, porque nunca fica fechada com um mago dentro (§12.1).
- **Microfone aberto por padrão:** a detecção de voz do two-voip abre a transmissão. No modo de segurar para falar, só `voice_ptt` abre.
- **Microfone que não funciona:** se o aparelho não abre ou fica 2 s sem entregar som, o painel diz o que conferir. No Windows, um botão abre a tela de permissão do sistema. Quando a janela do jogo volta a ter foco, ele tenta abrir de novo.
- **Atraso que se acumula:** uma frase que começou atrasada continuaria atrasada até o fim. Se no último segundo todos os sons chegaram com mais de 60 ms de folga, o resto toca um pouco mais rápido (até 1,08×) até recuperar.
- **Chapéu e barba:** `WizardVoiceModifier` soma o tremor às molas da camada de vida, com o RMS do que está sendo ouvido naquele instante. No próprio mago, é o RMS do microfone enquanto transmite.
  Só fala balança: o RMS precisa passar de 0,05 por 0,1 s seguido, e a partir daí o tremor segue a voz até 1 s depois da última vez. O clique de uma tecla abre a transmissão, mas acaba antes disso.
  A detecção que abre a transmissão não mudou, então os amigos continuam ouvindo o que ouviam, inclusive o teclado. Alguém falando perto do microfone ainda balança o chapéu: para o jogo, é uma voz como a do jogador.
- **Volume de cada amigo (M1.7):** fica salvo pela identidade estável (§7) e vale nas próximas sessões, seja qual for a ordem de entrada. De perto também: 50 % são 6 dB a menos, e 200 % são 6 dB a mais. O mudo do próprio microfone vale até fechar o jogo, em todas as salas e partidas.
- **Eco (M2.20):** o corte de eco do two-voip fica sempre ligado, para quem joga com caixa de som. Ele compara o microfone com o som do jogo, lido por um `AudioEffectCapture` que o two-voip põe no fim do bus `Master`: som que não passe por ali volta como eco.
- **O som da caixa não pode chegar atrasado ao corte:** 20 a 40 ms já bastam para o eco voltar em alguns PCs. O atraso cresce quando o som da caixa falha ou quando o relógio dela corre mais que o do microfone, e o two-voip não o recupera. Por isso, uma vez por segundo, `VoiceMicrophone` descarta o que sobrou.
- **O corte precisa aquecer antes de alguém falar:** um corte novo trata como eco tudo o que a caixa toca, até o ambiente, e leva junto as primeiras palavras do jogador. Ele só para depois de 6 s de som sem eco nenhum. Por isso `VoiceMicrophone` lhe dá 10 s de som ao abrir o jogo, e de novo quando o aparelho muda de taxa. Custa uns 70 ms. O microfone desse aquecimento leva um chiado fraco: com silêncio puro, o corte tiraria mais de quem fala junto com o amigo.
- **O som do jogo nunca é igual dos dois lados:** o corte recomeça do zero quando o som passa de mono para estéreo, e outra vez depois de 5 min em mono. O `AudioEffectPanner` do bus `Master` deixa os lados 0,02 % diferentes, o que ninguém ouve. Sem ele, a perda volta para quem espera na sala.
- **Saída 5.1 ou 7.1:** o corte não funciona, porque o Godot grava todos os pares de canais no mesmo `AudioEffectCapture`, um depois do outro. O eco volta como antes, e a voz não piora.

Medido em 24/12/2026, da entrada do microfone de um jogo à saída do alto-falante do outro (limite: 300 ms).
As medidas são de antes de a vassoura do M1.3 entrar na partida.
Os aparelhos de áudio são virtuais, a voz é sintética, e as palavras foram conferidas por transcrição automática.

Três jogos no mesmo PC Linux, por ENet, com 75 ms ±10 de ida e perda de 2 % simulados, duas frases por caso:

| Caso | Atraso: mediana de cada frase (maior) | Volume | Palavras |
| --- | --- | --- | --- |
| 2 m | 214 e 221 (229) ms | -17 e -21 dB | quase todas certas |
| 10 m | 195 e 208 (213) ms | -29 e -30 dB | quase todas certas |
| 25 m | 213 e 215 (220) ms | -44 e -45 dB | algumas trocadas |
| Caindo no abismo | - | silêncio | nenhuma |
| Entre dois clientes, repassada pelo host (só no ENet, desde o M1.6) | 311 a 321 ms: **estoura o limite** | - | - |

Com caixa de som aberta (M2.20), dois jogos no mesmo PC Linux, com a rede e os aparelhos virtuais do caso acima, os sons do jogo ligados e a vassoura já na partida.
Entre a caixa e o microfone entra a acústica de quatro PCs reais, tirada das gravações públicas do [AEC Challenge](https://github.com/microsoft/AEC-Challenge) da Microsoft.
São três frases do amigo por PC, e depois frases de quem está com a caixa:

| | Sem o corte | Com o corte |
| --- | --- | --- |
| Tempo em que o amigo se ouve de volta enquanto fala | 70 a 79 % | 0 a 20 %, metade das frases até 3 % |
| Palavras dele reconhecidas nesse retorno | 50 a 94 % | nenhuma em 11 das 12 frases, 11 % na outra |
| Atraso até a caixa de som: mediana por PC (maior) | 219 a 231 (244) ms | 231 a 238 (254) ms |
| Atraso até o amigo: mediana por PC (maior) | 203 a 239 (250) ms | 231 a 235 (245) ms |
| Palavras de quem está com a caixa, falando sozinho | 83 a 94 % | 83 a 89 % |
| Palavras de quem está com a caixa, com os dois falando juntos | 72 a 89 % | **17 a 89 %** |

Desde o aquecimento do corte, nos mesmos quatro PCs, com oito jogos de cada versão medidos no mesmo dia:

| | Sem o aquecimento | Com o aquecimento |
| --- | --- | --- |
| Tempo em que o amigo se ouve de volta enquanto fala | 0 a 26 %, média de 7 % | 0 a 18 %, média de 3 % |
| Palavras dele reconhecidas nesse retorno | nenhuma em 23 das 24 frases | nenhuma nas 24 frases |
| Maior atraso, até a caixa ou até o amigo | 275 ms | 259 ms |
| Palavras de quem está com a caixa, com os dois falando juntos | 61 a 94 %, média de 80 % | **33 a 100 %, média de 71 %** |

O aquecimento tem dois custos, só com caixa aberta: a última linha da tabela, e mais eco nos primeiros 5 s de um amigo que fala logo ao entrar.
Nas gravações de 24 PCs, o tempo com som voltando nesses 5 s subiu de 24 para 31 % (média), e depois deles caiu de 15 para 11 %.

Com fone, o corte não mudou nem as palavras nem o atraso.
Nas gravações de 24 PCs reais, passadas pelo mesmo microfone do jogo, o tempo com som voltando caiu de 90 % para 8 % (mediana); no pior PC, de 100 % para 49 %.
Com o relógio da caixa correndo mais que o do microfone, acelerado para caber em 90 s, o amigo voltava a se ouvir em até 57 % do tempo sem o descarte, e em até 9 % com ele.
Falta conferir com gente de verdade, numa casa, com caixa e microfone de verdade.

Pela internet, entre um host Linux e um cliente Windows Server 2025, duas máquinas do GitHub que só se falavam pelo relay da Valve (app 480, sessões anônimas, conexão direta desligada).
O jogo é o de produção, por ENet, e um programa à parte leva os pacotes dele pelo relay.
O cliente devolve ao próprio microfone o que ouve; assim o host mede a ida e a volta num relógio só, e cada trecho é a metade:

| Ping da Steam | Ida e volta: mediana de cada frase (maior) | Cada trecho | Palavras depois da ida e da volta |
| --- | --- | --- | --- |
| 44 ms | 425 a 456 (480) ms | **212 a 228 (240) ms** | quase todas certas |
| 6 ms | 392 a 411 (445) ms | **196 a 206 (223) ms** | todas certas |

Na sala (M2.21), com o corte de eco ligado, três jogos no mesmo PC Linux, por ENet, 40 ms ±5 de ida e perda de 1 %, aparelhos virtuais e voz sintética:

| Caso | Medido |
| --- | --- |
| A mesma frase dita por cada um dos três | -15,4 a -16,8 dB em quem ouve |
| Atraso até o host e até o outro cliente | 196 a 222 ms e 245 a 261 ms, uma medida por frase |
| Alguém fala enquanto a arena abre | O microfone não é reaberto, e a frase perde de 0,20 a 0,24 s, enquanto o jogo carrega |
| Primeira frase de quem ainda ouviu pouco os amigos: sete jogos de dois, na sala e na partida, sem perda de pacotes | Nada se perde. Sem o aquecimento do corte de eco, sumiam de 0,04 a 0,26 s em cada um |

A perda é o tempo em que o jogo para para carregar, então depende do PC: desenhando sem placa de vídeo, a pausa foi de 2,9 s.
Com a pausa alongada de propósito para 0,9 e 2,2 s, o atraso voltou a 0,2 s logo na frase seguinte.
Falta medir num PC com placa.

Num PC com Windows 11, trocando a permissão na tela de ajustes do sistema: com ela desligada, o painel mostra a ajuda e o botão abre a tela certa.
Ligada de novo, o microfone volta quando o jogador volta ao jogo, sem reiniciar, tenha o jogo aberto antes ou depois do bloqueio.
A lista de aparelhos, segurar para falar, o mudo e um aparelho salvo que não existe mais também foram conferidos ali.

### 7.5 Caixas em rede (M1.4)

Nó `CrateSync` (`scenes/objects/crate_sync.gd`) em `online_world.tscn`, depois da vassoura; as caixas são os filhos de `Crates` (`scenes/objects/shared_crate.tscn`), e o número de cada uma é a ordem delas ali.
Só o host move caixas. O loot (§7.10) vai pelo mesmo caminho.
Os quatro carrinhos (`scenes/world/shopping_cart.tscn`) também: são caixas pesadas de metal, que a mão, o cesto, o guincho e as magias pegam. Não valem moedas, e a cada noite voltam para as vagas deles na ilha.
As sete minas de mola (§7.13) vão pelo mesmo caminho, mas nem a mão, nem o cesto, nem o guincho as pega.

| RPC (`CrateSync`) | Direção e modo | Parâmetros | Quando | Validação |
| --- | --- | --- | --- | --- |
| `request_hands` | qualquer jogador→host, o host inclusive, `reliable` | `act: PlayerHands.Act` (`GRAB`, `PUT_DOWN`, `THROW`, `TAKE_OUT`, `USE`, `STOP_USE`), `crate: int` (-1 quando não é pegar), `aim: Vector3` (para onde a câmera olha), `charge: float` (força do arremesso) | O jogador pega, solta, guarda, arremessa ou tira do cesto, ou aperta e solta a tecla de um item de uso (§7.10) | Vale só para as mãos de quem enviou, que não pode estar sentado nem tombado. Usar vale só para o que está nelas, qualquer que seja `crate`. Pegar exige caixa livre, ou pesada na mão de um mago só, a até 4,2 m do peito (com folga para o atraso) e sem parede no meio. Número inválido é ignorado |
| `share_holder` | host→cliente, `reliable` | `crate: int`, `holder: int` (`peer_id`, 0 = ninguém), `helper: int` (`peer_id` de quem segura a outra ponta, 0 = ninguém), `launch: Vector3` (velocidade com que saiu das últimas mãos) | A cada mudança e quando alguém entra na arena | Só o host pode chamar |
| `share_basket` | host→cliente, `reliable` | `crates: PackedInt32Array` (de baixo para cima), `laterals: PackedFloat32Array` (para que lado cada uma pesa) | A cada mudança e quando alguém entra na arena | Só o host pode chamar |
| `share_places` | host→cliente, `unreliable`, 30 Hz | `places: Array[PackedByteArray]` (`BodySnapshot` de cada caixa; em `flags`, a integridade em porcento nos 7 bits de baixo, o bit 7 para item ligado e, nos bits 8 a 14, o tipo do item: o lugar dele em `NightPool.KINDS` mais 1, ou 0 para nenhum; numa mina, os bits de baixo são o `SpringMine.State`; em todas, o bit 15 diz que o host a tinha na mão) | Sempre | Só o host pode chamar. Pacote atrasado ou com número inválido é ignorado |

- **Na mão ou no cesto:** a caixa acompanha o mago ou a vassoura com o mesmo código em todos os computadores (`CarryHands`, `BroomCargo`), então nunca fica para trás deles.
- **Solta ou no gancho:** nos clientes ela aparece 100 ms atrás, com as regras da §7.1, como a vassoura que a puxa.
  Quando corre a mais de 1 m/s, ela não empurra o mago local do cliente, como o mago dos outros (§7.2), a não ser quem está em cima dela.
  O mago tombado também passa por ela, ande ela ou não: quem a gangorra arremessa com o livro na mão bateria no livro atrasado (§7.14).
  Para os outros, parada, ela é sólida.
- **Dois ao mesmo tempo:** fica com quem o host ouviu primeiro; o outro recebe a recusa `&"crate_taken"`. Se a caixa é pesada, o segundo pega a outra ponta e a recusa é do terceiro.
- **Pesada a dois (M2.9):** a caixa continua na frente de quem a pegou, e os dois andam e pulam como com uma leve. Quem ajuda anda 20 % mais rápido, para não ficar para trás, e olha para a caixa. Ele larga com E, ao tombar, ao sentar ou a mais de 3,2 m dela, e quem a pegou segue sozinho.
- **Quem tomba ou sai da sala** larga a caixa ali mesmo.
- **Mago posto em outro lugar** (o host o devolve, ou a vassoura atraca em outra ilha) leva junto o que tem nas mãos.
- **Batida acima de 4 m/s (M2.7c):** as faíscas não passam pela rede.
  Cada computador acha a batida na velocidade da caixa que mostra (`scenes/vfx/fragile_hits.gd`), e isso é só visual: o dano ao loot é decisão do host (§7.10), não destas faíscas.
  Enquanto a foto mostrada ainda é de uma caixa na mão (bit 15), ela não bate: quem tomba a solta na hora, mas a vê atrasada, ainda no movimento das mãos.
- **Nada se perde:** caixa, chapéu ou barba que passa do limite da arena volta ao `PropReturnPoint`. O Grimório é a exceção (§7.7).
- **Embarcar com a caixa na mão não dá:** guarde no cesto, com E perto da vassoura, ou solte antes.

Medido em 24/12/2026 com `tests/winch_sync_check.gd` e `tests/crate_sync_check.gd`, no mesmo PC Linux, dois a quatro jogos, com atraso, variação e perda simulados (`tc netem`).
A distância é a da caixa solta na tela de cada jogo até o caminho que ela fez no host, e a tabela traz a pior de três rodadas.
O limite do gate é 0,5 m:

| Maior distância | Mesmo PC | 150 ms ±20, perda 2 % | 250 ms ±20, perda 5 % |
| --- | --- | --- | --- |
| Rebocada e solta | 0,01 m | 0,06 m | 0,06 m |
| Içada pelo teto e levada | 0,01 m | 0,07 m | 0,07 m |
| Arremessada | 0,05 m | 0,05 m | 0,17 m |

### 7.6 Queda, resgate e ajuda (M2.9)

Nó `RescueSync` (`scenes/player/rescue_sync.gd`) em `online_world.tscn`, depois das caixas.
O host decide em que ponto da queda cada mago está (`RescueSync.Fall`), e cada computador mostra com o mesmo código: paraquedas, layer do guincho, avisos e a tela que escurece.

| RPC (`RescueSync`) | Direção e modo | Parâmetros | Quando | Validação |
| --- | --- | --- | --- | --- |
| `share_fall` | host→cliente, `reliable` | `slot: int` (lugar na sala), `fall: Fall` (`NONE`, `GLIDING`, `HOOKED`, `LOST`, `HOISTED`, `RESCUED`), `price: int` (resgate deste ciclo, 0 no treino livre) | A cada mudança e, para quem está caindo, quando alguém entra na arena | Só o host pode chamar |
| `request_call` | qualquer jogador→host, o host inclusive, `reliable` | nenhum | O jogador aperta `ping_wheel` enquanto plana | Vale só para o mago de quem enviou, planando, uma vez por segundo |
| `share_call` | host→cliente, `reliable` | `slot: int` | O chamado foi aceito: o balão Ajuda! aparece sobre o paraquedas (§7.8) | Só o host pode chamar |
| `request_help` | qualquer jogador→host, o host inclusive, `reliable` | `slot: int` (o amigo tombado) | E perto de um amigo tombado | Quem ajuda está de pé, fora do assento, de mãos livres e a até 3,9 m (com folga para o atraso). Um tombo só é encurtado uma vez |
| `share_help` | host→cliente, `reliable` | `slot: int` | A ajuda foi aceita | Só o host pode chamar. O computador de quem tombou corta pela metade o tempo que faltava |

- **Quem está caindo:** o mago fora do assento em `GreyboxArena.is_in_abyss(position)`, 1 m abaixo dos `SpawnPoints` do último `Haven` (§12.1). O chapéu abre logo abaixo da ilha onde o grupo está, seja qual for a altura dela.
- **6 s de paraquedas** (`GLIDING`): o chapéu abre e o mago desce a 0,8 m/s, com o direcional valendo. O guincho engata nele.
- **No gancho** (`HOOKED`): o tempo para, e o mago fica onde o gancho está em todos os computadores. O host não ouve onde o cliente diz estar. A 1,2 m do nariz da vassoura ele está a bordo (`HOISTED`), de graça, e o que tinha na mão vai para o cesto.
- **Mais 2 s** (`LOST`): o paraquedas fecha, o guincho não engata mais e a tela dele escurece.
- **Aos 8 s** (`RESCUED`): o grupo paga `EconomyManager.pay_rescue()`, o mago aparece no primeiro assento livre e o que tinha na mão fica para trás com 20 % a menos de integridade. Dali o item cai no abismo e volta ao `PropReturnPoint` como qualquer outro (§7.5). O Grimório não perde integridade: cai, e fica no balão à espera do resgate (§7.7).
- **Vassoura cheia:** só acontece quando a sala cresceu com ela no ar. O mago volta ao ponto de partida mais próximo.
- **Sozinho na base** (`Expedition.is_free_training()`): o resgate é de graça, `price` vai 0 e o saldo salvo do grupo não muda. Quem fica sozinho no meio da noite paga.
- **Treino no mesmo PC:** não tem `RescueSync`, e a arena devolve o mago na hora, como no M0.

### 7.7 Grimório, altares e Contrato (M2.4)

O Grimório é a terceira caixa de `Crates` (`scenes/objects/grimoire.tscn`): pegar, soltar, guardar, arremessar e içar passam pela §7.5, sem RPC próprio.
O nó `GrimoireSync` (`scenes/objects/grimoire_sync.gd`), de `online_world.tscn`, cuida do que está escrito nele e do resgate.
Só o host mede as cópias e o relógio.

| RPC (`GrimoireSync`) | Direção e modo | Parâmetros | Quando | Validação |
| --- | --- | --- | --- | --- |
| `share_book` | host→cliente, `reliable` | `copied: PackedInt32Array` (altares já copiados, na ordem), `copying: int` (o altar que está sendo copiado, -1 = nenhum), `drift_s: float` (segundos para o resgate, -1 = a salvo, 0 = perdido) | A cada mudança e quando alguém entra na arena | Só o host pode chamar |
| `share_bucket` | host→cliente, `reliable` | nenhum | O livro se perdeu na noite 1 do ciclo 1, e o grupo ainda não tinha o Balde furado | Só o host pode chamar. Cada computador põe `&"leaky_bucket"` em `cosmetics_unlocked` e avisa no HUD |

- **Altar pelo número:** a ordem do grupo `spell_altars` na árvore, igual em todos os computadores. O `IslandBuilder` mantém essa ordem, porque cria os módulos uma vez só (§7.12). O altar elevado é o último, porque o `PuzzleSync` vem depois da ilha na árvore (§7.14).
- **Copiar não tem pedido:** ficar 3 s com o livro nas mãos a até 2,6 m de um altar aceso. O host já sabe quem tem o livro e onde está, então não há intenção para forjar. Sair de perto, soltar o livro ou cair recomeça a conta.
- **A cópia se ouve** a 10 m do livro, duas vezes por segundo, até acabar (§5.5).
- **Um por altar por noite:** copiado, o altar apaga em todos os computadores até a próxima noite, mesmo que o livro se perca.
- **Livro (`Grimoire`):** `write(book)` põe nas páginas as magias, as cargas que ainda restam (§7.9) e quanto a Guilda paga, com as contas do `EconomyManager` (§5.3). Ele abre para quem o lê e enquanto copia.
- **Queda:** fora da arena, o livro não volta ao `PropReturnPoint`: o `GreyboxArena` emite `grimoire_fell`, e ele fica preso a um balão, com um farol e um relógio de 60 s, na altura de quem está na borda. A mão de alguém, o gancho do guincho ou a Troca de Lugar (§7.9) é o resgate. Quem cai com ele na mão continua com ele no paraquedas, e só o resgate pago o deixa para trás (§7.6). Depois disso ele some até a próxima noite.
- **Noite nova:** o livro volta em branco ao `BookStand`, ao lado do pouso da base, saindo de onde estiver, e todos os altares acendem. Isso é quando a venda fecha (§7.10): até lá, as magias copiadas ficam nele.
- **Contrato (`guild_contract.tscn`):** cada mago tem o seu, filho do `HandsController`. Não é item de pegar: é uma folha que desenrola nas mãos enquanto a tecla está apertada, com a noite, o ciclo, a cota, as moedas e a taxa que este computador ouviu do host (§5.3). Depois da primeira venda, abrir de novo mostra o verso, com os carimbos da noite, e a próxima vez a frente outra vez.
- **Recusas e avisos no HUD:** `&"book_taken"`, `&"book_adrift"`, `&"book_lost"`, `&"contract_hands_full"`.

`tests/grimoire_check.gd` joga tudo isso com três jogos no mesmo PC.

### 7.8 Sinais, saudação e legendas (M2.13)

Nó `ArenaSignals` (`scenes/signals/arena_signals.tscn`) em `online_world.tscn`, antes do `RescueSync`.
O jogador escolhe na roda (§2.4), o host confere, e todos os computadores mostram quem disse o quê e onde.
Pela rede vai só o número do sinal, a posição dele em `ArenaSignals.choices`, em sentido horário a partir do topo: Sobe!, Cuidado!, Ali!, Ajuda!, Desce!, Espera!, Beleza! e Saudação.

| RPC (`ArenaSignals`) | Direção e modo | Parâmetros | Quando | Validação |
| --- | --- | --- | --- | --- |
| `request_signal` | qualquer jogador→host, o host inclusive, `reliable` | `index: int` (qual sinal), `place: Vector3` (para onde o jogador olhava ao abrir a roda) | O jogador envia pela roda | Vale só para o mago de quem enviou, uma vez a cada 0,6 s. Número fora da lista, lugar inválido e lugar marcado a mais de 320 m do mago são ignorados |
| `share_signal` | host→cliente, `reliable` | `slot: int` (lugar na sala), `index: int`, `place: Vector3` | O sinal foi aceito | Só o host pode chamar |

- **Balão:** um por jogador, com a cor dele, sempre do mesmo tamanho na tela e visto através de paredes. Cuidado! e Ali! ficam 6 s no lugar apontado; os outros, 3,6 s sobre a cabeça de quem enviou. Fora da vista, o balão espera na borda da tela daquele lado. O sinal novo troca o anterior do mesmo jogador.
- **O chamado de quem cai** (§7.6) é o mesmo balão, com Ajuda!, sobre o paraquedas.
- **Saudação:** o `WizardGreeting` levanta o chapéu e leva a corneta de bolso à barba por 1,7 s, por cima do que o corpo estiver fazendo. Quem carrega uma caixa ou lê não tem mão livre: só o chapéu pula. O som sai do lugar do mago. O dos outros sinais toca igual para todos, porque quem está longe também precisa notar.
- **Legendas:** a `CaptionList` fica no canto da voz, em cima de quem está falando e mais alta que o aviso do pé da tela, e escreve os sons do mundo que têm `caption` (§5.2). Cada linha tem uma seta para o lado de onde veio o som, como a câmera vê: para cima é à frente, para baixo é atrás. Entram os sons a até 45 m, o alcance dos sons do mundo, por 3 s, e no máximo quatro linhas. O mesmo som de novo renova a linha dele. O que a Rádio Fenda anuncia (§7.16) não tem seta, porque vem de toda parte, e fica 0,06 s por letra, porque é mais longo. O nome de quem fala tem a mesma seta.
- **Ainda não:** ligar e desligar as legendas e escolher o tamanho delas é do M4.6, com o resto dos ajustes.

### 7.9 Magias (M2.5)

O nó `SpellSync` (`scenes/objects/spells/spell_sync.gd`), o último de `online_world.tscn`, conta as cargas e decide quem lança o quê.
Cada magia é um `SpellData` da lista `SpellSync.SPELLS` e uma cena que estende `SpellEffect`, na mesma pasta: `find` diz em quem ela pega, `act` a aplica no host e `show_cast` a mostra em todos.
Uma magia nova entra com um `.tres`, uma cena e uma linha na lista. `why_nothing` troca a recusa de quando não há em quem pegar.

| RPC (`SpellSync`) | Direção e modo | Parâmetros | Quando | Validação |
| --- | --- | --- | --- | --- |
| `request_cast` | cliente→host, `reliable` | `spell: int` (a posição em `SPELLS`), `aim: Vector3` (para onde a câmera olha) | Clique direito ou RT, a pé | A magia existe, `aim` é finito, o mago está fora da vassoura e do gancho e não está tombado; há carga, o descanso acabou e há alvo. O host procura o alvo de novo, da posição que ele conhece |
| `share_charges` | host→cliente, `reliable` | `left: PackedInt32Array` (cargas que restam, na ordem de `SPELLS`) | A cada mudança e quando alguém entra na arena | Só o host pode chamar |
| `show_cast` | host→cliente, `reliable` | `spell: int`, `slot: int` (quem lançou), `from: Vector3`, `to: Vector3`, `who: int` (o primeiro atingido: o lugar de um mago, 4 mais o número de um inimigo (§7.15), ou -1 = nenhum dos dois) | A cada magia lançada | Só o host pode chamar |

- **Cargas do grupo:** cada cópia no Grimório dá uma, e cada página arrancada equipada dá as dela (§4.4), até `max_charges`. Qualquer um lança, com o livro na mão de quem for. Livro perdido leva as cargas dele, e noite nova zera o que foi gasto.
- **Descanso de cada um:** depois de lançar, o mago espera o `cooldown` daquela magia para lançar qualquer outra. Os amigos não esperam.
- **Alvo:** quem está mais perto do centro da mira, dentro do alcance e sem parede no meio. Um anel violeta (`SpellSight`, a mesma `aim_ring.tscn` do guincho) marca o alvo só na tela de quem mira.
- **Fogo amigo:** sempre ligado, sem confirmação.
- **Inimigos (M3.6):** são alvo como um mago.
  O Empurrão e o carrinho puxado pelo Ímã os derrubam pelo `knocked_s` deles, a Troca de Lugar os troca com quem lançou, e a Levitação os deixa 6 s sem ação.
- **Mudar de lugar de uma vez:** magos e inimigos só por `BodyJump.to` (`scenes/main/body_jump.gd`), que `place_wizard` e `BaseEnemy.put` já usam.
  Mudar a posição direto faz a física tratar o corpo como se ele corresse até lá em um tique, e o loot que ele toca sai voando.
- **Ruído:** quem lança é ouvido a `noise_radius` metros (§5.5).

| Magia | Alcance | `cooldown` | `max_charges` | `noise_radius` | O que faz |
| --- | --- | --- | --- | --- | --- |
| Empurrão Telecinético | 7 m, em leque | 2 s | 4 | 8 m | Lança a 10 m/s todo mago a pé e toda caixa solta à frente; a caixa pesada sai a 60% disso. O mago tomba por 1,4 s, perde o chapéu e solta o que carregava |
| Troca de Lugar | 14 m | 3 s | 4 | 6 m | Troca quem lançou com um mago ou uma caixa. Amigo a bordo perde o assento para quem lançou. Livro no balão fica a salvo, e quem lançou cai no lugar dele. Não pega onde o mago não cabe |
| Levitação Instável | 14 m, ou em si mesmo sem ninguém na mira | 3 s | 4 | 4 m | Por 6 s a gravidade cai a 35%, com um salto na hora, o ar balança o mago e ele quase não manda na direção |
| Ímã Caótico (M3.5) | 10 m em volta, para onde quer que se olhe | 3 s | 4 | 10 m | Puxa todo metal solto da layer 11 até onde a magia foi lançada: o loot a 9 m/s, que não quebra ao chegar, só se bater em algo no caminho, e o resto a 14 m/s. O que não é loot derruba por 1,4 s o mago que estiver no caminho |

Os números são hipótese até a telemetria do M3.11, como os da §4.3.

- **Quem flutua:** a locomoção é de cada computador (§7.2), então a Levitação muda o `WizardAir` (`scenes/player/wizard_air.gd`) no jogo do próprio mago quando o `show_cast` chega. O mesmo `WizardAir` cuida da descida de paraquedas (§7.6).
- **O que o Ímã não puxa:** o que está na mão, no cesto ou no gancho, o que já está a até 1,4 m e o que está atrás de uma parede. Por isso ele não tira a peça de trás da `PowerDoor` fechada (§12.1).
- **Como ele puxa:** só o host move as coisas, com um `MagnetPull` para cada uma, e os outros jogos as veem pelo `share_places` (§7.5). A puxada acaba quando a coisa chega, fica presa ou depois de 2,5 s. A mina de mola (§7.13) vem em pé, a 14 m/s, e dispara embaixo de quem a chamou.
- **Recusas no HUD:** `&"spell_spent"`, `&"spell_resting"`, `&"spell_no_target"`, `&"spell_no_metal"`.

`tests/spells_check.gd` joga as três primeiras com três jogos no mesmo PC, e `tests/magnet_check.gd`, o Ímã com dois.

### 7.10 Loot, venda da noite e oficina (M2.6)

Três nós de `online_world.tscn`: o `LootSync` (`scenes/objects/loot_sync.gd`), a `NightSale` (`scenes/world/night_sale.gd`) e a `BroomShop` (`scenes/world/broom_shop.gd`).
Só o host mede dano, vende e soma. Os outros pedem e mostram.

| RPC | Direção e modo | Parâmetros | Quando | Validação |
| --- | --- | --- | --- | --- |
| `NightSale.request_page` | qualquer jogador→host, o host inclusive, `reliable` | nenhum | E ou X no guichê 1. Na apuração, a próxima página do livro, e nenhuma depois da última. Na preparação, a próxima escolha das páginas guardadas | A noite está numa das duas fases e o mago de quem enviou está no guichê (2,4 m, com folga para o atraso) |
| `NightSale.request_sale` | qualquer jogador→host, o host inclusive, `reliable` | nenhum | O segundo E ou X no guichê 2 | A noite está na apuração e o mago está no guichê 2 |
| `NightSale.share_page` | host→cliente, `reliable` | `torn: int` (posição no livro, -1 = nenhuma), `is_full: bool` (a página dessa magia já tem 2 cargas) | A cada escolha e quando alguém entra na arena | Só o host pode chamar |
| `NightSale.share_sale` | host→cliente, `reliable` | `total: int` (moedas da venda), `outcome: NightSale.Outcome` (`NIGHT`, `QUOTA_PAID`, `QUOTA_MISSED`), `stamps: PackedInt32Array` (§5.3) | A venda fechou, depois do `share_night` da noite nova | Só o host pode chamar |
| `BroomShop.request_broom` | qualquer jogador→host, o host inclusive, `reliable` | `id: StringName` | O segundo E ou X num estande | O estande existe, o mago está nele, há moedas e o modelo é melhor que o do grupo |
| `BroomShop.share_purchase` | host→cliente, `reliable` | `id: StringName` | A compra foi feita | Só o host pode chamar. Só o carimbo, o som e, para quem não está diante do estande, o aviso: a vassoura em si vem no `share_night` |

- **`LootItem`** (`scenes/objects/loot_item.tscn`): uma caixa da §7.5 com um `ItemData`. Mão, cesto, guincho e magias servem para ele sem código próprio. Um item novo é um `.tres` e uma cena com a forma.
- **Piscina da noite (M2.12):** a cada noite o host sorteia com o `NightPool` (`scenes/objects/loot/night_pool.gd`) de 6 a 10 peças, das quais 1 a 3 são destaques, sem repetir. Os `LootItem` da ilha são sempre 13, três deles para o que a rota acrescenta (§7.11), e mais dois são os baús de balão da travessia (§4.5), que o sorteio nunca tira; os que sobram ficam vazios, sem forma, sem colisão e fora do grupo `grabbable`. Cada peça começa inteira em um `loot_spots`, e nada da noite anterior continua, vendido ou não. O sorteio sai da seed da ilha (§7.12): voltar da Expedição Diária para a ilha do grupo traz de volta as mesmas peças, nos mesmos lugares. Os carrinhos (§7.5) voltam para os `cart_spots` na mesma hora.
- **Sucata:** Lata vencida 15, Peça quebrada 25, Bateria de carro 35 e Engradado de garrafas 45, que pede as duas mãos. É sempre mais da metade da noite.
- **Destaques:** os seis itens de uso da tabela abaixo. A chance de cada quantidade fica em `HIGHLIGHT_ODDS`, e a de cada item, no `spawn_weight`. Com os pesos de hoje a média é de 35 moedas por peça (281 por noite), medida em 200 mil sorteios; `tests/night_pool_tests.gd` reprova fora de 33,5 a 36,5. **Item novo ou peso novo refaz essa conta.**
- **Atrás da porta:** na noite que tem gerador, a peça mais valiosa fora ele espera no `locked_spots`, dentro da loja que só o gerador abre (§12.1). Sem gerador, nada nasce ali.
- **Risco do lugar:** sorteados as peças e os lugares, a melhor peça que não está atrás da porta troca de lugar com a que caiu no módulo de maior `place_risk` (§4.4). `tests/risk_spots_check.gd` cobra isso em muitas noites.
- **Dano:** o host acha a batida com o `FragileHits`, o mesmo das faíscas, e muda a integridade, que já viaja com a posição (§7.5). A conta é de `ItemWorth.wear()`, e o que a rota tornou frágil perde mais (§7.11). Cada computador vê o valor cair, mostra as moedas perdidas no lugar e toca o som com a legenda "Algo quebrou". A peça também muda de cara: inteira, gasta ou sucata (§10). Na mão e no cesto nada quebra, nem nos 0,6 s depois de alguém soltar com E: a altura das mãos sozinha já passa dos 4 m/s para uma peça pequena. Arremesso e queda valem sempre.

| Item | Moedas | Uso | O que faz | Ruído |
| --- | --- | --- | --- | --- |
| Buzina de caminhão | 40 | F, um toque | Quem está de pé a até 5 m, menos quem a toca, pula de susto na própria tela | 25 m |
| Torradeira amaldiçoada | 70 | F, um toque | Luz por 12 s, também no chão, e o sinal de atordoar por 3 s o que está a até 4 m | 10 m, a cada segundo ligada |
| Extintor arcano | 90 | F, segurar | Empurra quem o segura para onde olha, a 20 m/s², e gasta 15 % do valor por segundo. Vazio, só serve para arremessar | não faz |
| Gerador portátil | 220 | F liga e desliga | Dá energia às portas a até 8 m (§12.1), também no chão | 12 m, a cada segundo ligado |
| Caixa registradora dourada | 260 | nenhum | A gaveta bate a cada 1,6 m andado com ela na mão | 12 m, a cada batida |
| Monitor CRT dourado | 320 | nenhum | 55 kg: pede as duas mãos, a ajuda de um amigo ou o guincho, e inclina a vassoura | não faz |

- **Quem decide o uso:** a tecla vai por `request_hands` (§7.5), e só o host liga e desliga o `ItemUse` (`scenes/objects/loot/item_use.gd`). Se está ligado, viaja com a posição do item, então quem entra no meio da noite vê certo. Luz, espuma, som e gaveta cada computador faz sozinho. Empurrão e susto também: cada computador move só o próprio mago.
- **O item continua ligado fora da mão**, menos o extintor, que para quando alguém o larga, tomba ou sai da sala.
- **Sinais para os inimigos, só no host:** `LootSync.noise_emitted(origin, radius, source_tag)` sai a cada ruído da tabela e a cada quebra (15 m), com o `id` do item em `source_tag`, e segue para o `NoiseSystem` (§5.5). `LootSync.stun_emitted(origin, radius, seconds)` sai uma vez por torrada, e o `EnemySync` o leva aos inimigos pequenos (§7.13).
- **O que é vendido:** o livro e a sucata que estão no `reach` da base, no chão, na mão ou no cesto. O que ficou na ilha não conta, e o livro no balão também não.
- **Balcão (`SaleCounter`):** as duas telas têm o que este computador ouviu do host. Fora da apuração, a de venda mostra a cota, as moedas e a noite, e a de páginas mostra quais vão na próxima noite, com as cargas de cada uma.
- **Página:** a tela mostra quanto a venda perde sem aquela cópia e quanto o livro rende sem ela, antes de alguém confirmar.
- **Duas vezes para valer:** `ConfirmPoint` é um `Interactable` que na primeira vez só troca as palavras e na segunda, em até 5 s, emite `confirmed`. O `PurchasePoint` é um deles com preço: diz quantas moedas faltam ou, na segunda pergunta, quantas sobram e quanto a cota pede.
- **Ninguém sai com a venda aberta:** a vassoura volta ao pouso e o HUD diz por quê (`sale_open`).
- **Carimbos (`NightStamps`):** "Mão de Alface", para quem segurou por último o que mais perdeu moedas em batidas; "Calvo de Guerra", para quem mais perdeu chapéu ou barba; "Passageiro Clandestino", para quem menos usou os controles, com pelo menos 20 s de voo e outro a bordo para comparar. Empate fica com o lugar mais baixo. Sem ninguém, a folha diz "Nada consta".
- **Registro:** a cada venda o host acrescenta uma linha ao registro da economia (§8.1).
- **Vassoura:** todos os computadores trocam o `BroomData` e o `kit` da mesma vassoura quando `broom_id` muda, também depois de abrir um save ou de perder a cota. Quem está a bordo continua no lugar.

`tests/night_sale_check.gd` joga a venda com três jogos no mesmo PC, `tests/dual_use_check.gd` faz o mesmo com os seis itens de uso, e o `tests/expedition_check.gd` fecha a noite depois da viagem.

### 7.11 Mapa Estelar e espelho (M2.10)

Dois nós de `online_world.tscn`: o `RouteChoice` (`scenes/world/route_choice.gd`) e o `Wardrobe` (`scenes/world/wardrobe.gd`).
Só o host sorteia, vende e veste.
Nada abre em tela cheia: tudo está na vila, à vista de todos, e se usa com E ou X.

| RPC | Direção e modo | Parâmetros | Quando | Validação |
| --- | --- | --- | --- | --- |
| `RouteChoice.request_route` | qualquer jogador→host, o host inclusive, `reliable` | nenhum | E ou X no guichê 3: a próxima rota, a Expedição Diária depois da terceira, e a primeira depois dela | A noite está na preparação e o mago de quem enviou está no guichê (com folga para o atraso) |
| `RouteChoice.share_route` | host→cliente, `reliable` | `draw: int` (o sorteio da noite), `picked: int` (0 a 2, ou 3 = Expedição Diária), `day: int` (o dia UTC dela, contado desde 1970) | Noite nova, a cada escolha e quando alguém entra na arena | Só o host pode chamar |
| `Wardrobe.request_cosmetic` | qualquer jogador→host, o host inclusive, `reliable` | `id: StringName` | O segundo E ou X num chapéu ou barba à venda, ou o primeiro num que o grupo já tem | O estande existe, o mago está nele e o grupo tem a peça ou as moedas para ela |
| `Wardrobe.share_looks` | host→cliente, `reliable` | `looks: Dictionary[int, Dictionary]` (por lugar na sala, o `id` em cada `slot`), `changed: int` (o lugar de quem acabou de trocar, -1 = ninguém) | A cada troca e quando alguém entra na arena | Só o host pode chamar |

- **As três rotas:** `RouteChoice.routes_of(draw, cycle)` dá as mesmas em todos os computadores. Os modificadores valem 1 ou 2 de risco, e o risco da rota é a soma: a primeira tem um de 1, a segunda um de 2, a terceira um de cada. Nenhum aparece em duas rotas.
- **Risco paga:** `RouteChoice` multiplica o `loot_value_mult` de `tonight` por `EconomyData.route_pay(risco)`, 1,00 / 1,25 / 1,50 hoje (§4.4).
  O mapa escreve "PEÇAS +25%" embaixo do risco das rotas 2 e 3, e embaixo de "DIÁRIA" quando ela tem mais que 1 de risco.
- **Escolha do grupo:** uma só, de quem mexer por último, até a vassoura sair. Sem ninguém mexer, vale a de menor risco.
- **Expedição Diária da A.R.C.A. (M3.11):** a quarta estrela do mapa.
  No mesmo dia UTC, todo grupo do mundo encontra a mesma travessia (§4.5), a mesma ilha, as mesmas peças, armadilhas e inimigos nos mesmos lugares, e a mesma rota.
  Tudo sai de `IslandLayout.seed_of_day(day)`, sem servidor e sem salvar nada.
  O risco muda com o dia, de 1 a 3, e os modificadores são sempre os do ciclo 1, para o ciclo do grupo não mudar a rota.
  O dia é o do relógio do host, então um convidado com o relógio errado voa a mesma.
  A noite vale como as outras: as moedas entram na cota, e na noite seguinte o grupo volta às ilhas dele.
  O placar da Steam é outro item, opcional, do M4.
- **Efeitos (M3.4a):** `RouteChoice.tonight` é um `RouteModifierData` com a soma do que os modificadores da rota fazem, igual em todos os computadores e sem RPC próprio: cada um o calcula do mesmo sorteio.
  Vale da saída da vassoura até a noite seguinte; na preparação não muda nada.
  Quem aplica escuta `tonight_changed`, que pode vir repetido, e quem entra no meio recebe tudo com o `share_route`.
  Até ele chegar não há rota nenhuma, mesmo com a vassoura já na viagem.
  O host decide inimigos e peças; preço, ninhos e luz cada computador aplica sozinho.

| Modificador | Risco | O que muda | Quem aplica |
| --- | --- | --- | --- |
| Bandos de Pombos | 1 | Cinco pombos em vez de dois, cada um com o seu ninho | `NightEnemies` (§7.15) |
| Loot Frágil Valioso | 1 | Cada peça vale 1,5 vez, em moedas inteiras, e cada pancada tira o dobro da integridade | `LootItem`; a pancada em `ItemWorth.wear()` |
| Ventania (desde o ciclo 2) | 1 | Toda rajada da travessia sopra 1,5 vez mais forte (`gust_strength_mult`), e três nuvens iguais sopram nas bordas da ilha (`edge_gusts`) | `Crossing` (§4.5) e `EdgeGusts` (`scenes/world/edge_gusts.gd`) |
| Apagão | 2 | Só lanternas e torradeiras iluminam a ilha, e cada mago tem uma lanterna | `Blackout` (`scenes/world/blackout.gd`) |
| Fiscal em patrulha reforçada | 2 | Três Fiscais em vez de um | `NightEnemies` |
| Câmara Fria Aberta (desde o ciclo 2) | 2 | Três peças a mais, um destaque e duas sucatas, nos lugares livres da câmara fria e, se faltar, em outros; três Manequins em vez de um | `LootSync` e `NightEnemies` |

- **Apagão:** na ilha somem o sol, quase todo o céu, a lâmpada da câmara fria, o brilho dos altares, os neons e as vitrines (`Mood.BLACKOUT`, §10).
  Ficam as luzes do grupo `warding_lights`; o farol da vassoura e o sinal do Grimório perdido, que não são da ilha; e o que brilha sem iluminar: cristais, anéis e poças de ácido.
  A Guilda empresta uma lanterna a cada mago (`lent_lantern.tscn`), porque a loja não vende equipamento.
  Ela fica presa ao cinto, então não ocupa as mãos, não cai no tombo e não se perde, e volta para a Guilda no começo da noite seguinte.
  Ela ilumina, mas não atrasa a Sombra de Fenda: não está em `warding_lights`, senão a Sombra não assustaria ninguém nessa rota.
- **Ventania:** é a rajada da travessia, com o mesmo `Gust`, o mesmo `RouteData` e o mesmo aviso de 2 s, visto e ouvido, antes de qualquer força.
  As nuvens da ilha ficam sobre o abismo e sopram para dentro, então o vento nunca joga ninguém da borda.
  A seed da noite escolhe três dos seis `gust_spots`, iguais em todos os computadores.
  Elas sopram uma de cada vez, em rodízio pelo relógio do `TrapSync`: os ventos não se somam, e quem ouve o aviso procura uma nuvem só.
  Uma parede no caminho do vento abriga, e quem move cada coisa é o mesmo das armadilhas (§7.13).
  A vassoura sente a borda como sente a travessia, menos o que o `wind_resistance` segura, e ancorada não sente nada.
  Nenhum controle muda, e nada vira a vassoura.
- **Modificador novo:** um `.tres` em `data/modifiers/`, uma linha em `RouteChoice.MODIFIERS` e, se o efeito é novo, um campo em `RouteModifierData` e a conta dele em `joined()`. Cada risco precisa de dois ou mais já no ciclo 1.
- **Testes:** `RoomCheck` zera os efeitos e o ganho do risco, porque toda noite tem uma rota sorteada. O teste que trata deles responde `true` em `_has_route_effects()`.
- **Chapéus e barbas:** a compra é do grupo, sai do saldo e quem comprou já sai usando. Depois, cada mago usa o que quiser, e dois podem usar o mesmo. Usar de novo o que está na cabeça devolve o que o mago trouxe.
- **Onde fica guardado:** o que o grupo tem e o que o host usa vão para o save (§8). O que cada convidado usa vai para o mesmo save, no computador do host, pela identidade estável dele (§7): quem cai e volta, ou volta em outra sessão, já entra vestido. No save de outro host ele começa com o que veio com o mago.
- **Peça (`WornPieces`):** fica nos ossos `HatBone` e `BeardBone` e voa no tombo como a do modelo. Vestir pelo espelho traz de volta a que estava no chão. Ao lado dela, E ou X a põe de volta, e a dica na tela diz isso.
- **Espelho (`StandingMirror`):** uma segunda câmera desenha o reflexo só com alguém a menos de 7,5 m e o vidro à vista.

`tests/hub_terminals_check.gd` joga tudo isso com três jogos no mesmo PC, e as regras do sorteio estão em `tests/route_choice_tests.gd`. A Ventania tem o seu, `tests/gale_check.gd`, com dois jogos e um terceiro que entra depois.
`tests/next_session_check.gd` fecha a sala, abre o save de novo e confere quem volta vestido, e `tests/daily_expedition_check.gd` joga a Expedição Diária.

### 7.12 Ilha da noite por seed (M3.1)

A cada noite, os nove módulos do mercado se encaixam de um jeito novo atrás do estacionamento.
Cada computador monta a ilha sozinho e chega à mesma, porque só a seed da sala trafega.

| Peça | Contrato |
| --- | --- |
| `IslandLayout` (`scenes/world/island_layout.gd`) | A conta, sem cena montada. `compute_layout(seed)` devolve a célula de cada módulo, `bfs_reachable_count()` é a BFS e `doors_of(módulo)` lê os `module_connectors` da cena dele |
| `IslandBuilder` (`scenes/world/island_builder.gd`), em `Route/GeneratedModules` | Cria a passarela (`scenes/world/walkway.tscn`) e os módulos 2 a 10 uma vez, junta as peças de cada um (§10) e, com `arrange(seed)`, os muda de lugar a cada noite. `built_modules` são os nove, sempre na mesma ordem |

- **Seed da noite:** `IslandLayout.seed_of_night(world_seed, nights)`, com o `nights` do `GameManager` (§5.3).
  Quem entra no meio da noite recebe os dois e monta a mesma ilha.
  Na Expedição Diária vale `IslandLayout.seed_of_day(daily)`, igual em qualquer sala (§7.11).
- **Seed que não serve:** se a BFS não chega aos dez módulos, vale o número seguinte.
  De 2.000 números, 1.873 serviram de primeira, 117 no seguinte e 10 no outro.
  Dois números seguidos podem então dar a mesma ilha, mas nem a sala nem a noite seguinte usa um número seguido, porque `seed_of_night` os espalha.
  Entre 3.000 seeds de sala vizinhas e entre noites vizinhas de 999 salas, nenhuma ilha se repetiu.
  Depois de 32 tentativas, que nenhum número precisou, vale o `CANONICAL_LAYOUT`.
- **Grade:** cada módulo ocupa uma célula de 16 × 16 m, com a origem no centro, no chão, e nunca gira.
  Cada conector fica no meio de um lado, e é a posição dele que diz para onde a porta dá.
  Duas portas se ligam quando os conectores ficam no mesmo ponto.
- **Caminho do pouso:** a passarela sai do lado leste do estacionamento, contorna a loja fechada e termina na porta sul da entrada.
  Ela não muda de lugar, e a entrada também não.
- **`reach` da ilha:** a cada noite, `expand_reach_safely()` parte do `reach` do estacionamento e o abre só para `-Z` e `±X`, até cobrir o mercado.
  A `Expedition` dá esse espaço à arena no mesmo instante, senão ela devolveria quem estivesse no mercado novo.
- **Extremidade (GDD §4.2):** o escritório do cofre tem uma porta só, então é sempre um fim de caminho.
- **Porta que sobra** fica aberta para o céu ou para a parede do vizinho.
  Quem cai por ela volta como em qualquer borda (§7.6).
- **Loot e altares (M3.2):** o estacionamento tem dez `loot_spots` e dois altares, e cada módulo de 2 a 10 tem quatro pontos e um altar.
  A noite sorteia as peças entre os 46 pontos, então o grupo precisa entrar no mercado para achar tudo.
  Os altares são doze, três de cada magia. Um dos três do Ímã Caótico é o elevado, no teto das caixas, e só a gangorra leva até ele (§7.14).
  O `+Z` de cada altar dá para o chão livre de onde se copia.
  Um `loot_spots` ou um altar posto em outro módulo entra no sorteio e na contagem sem mudar o gerador.
- **Lugares para o que vem depois:** cada módulo tem dois `trap_spots`, que o `TrapSync` preenche (§7.13), e um ou dois `nest_spots`, onde o `NightEnemies` põe os ninhos (§7.15).
  A câmara fria tem três `mannequin_spots`, e a seed da noite escolhe em qual deles o Manequim espera (§7.15).
  As caixas têm o `seesaw_spots` e o `high_altar_spots`, e o escritório tem o `plate_door_spots`, que o `PuzzleSync` preenche (§7.14).
- **O que se vê é sólido (M3.2 e M3.3):** nos dez módulos, prateleiras, balcões, caixas, tetos e dutos seguram quem pisa neles.
  `tests/solid_as_seen.gd` compara, de cima do teto e de baixo dele, a altura do que é desenhado com a do que é sólido, e reprova diferença de 40 cm ou mais em um pedaço de 50 × 50 cm.
  Ficam de fora o `Dressing`, as copas das árvores e o que flutua sobre os altares.
- **Sempre a pé:** `tests/island_module_tests.gd` anda com a cápsula do mago de uma porta do módulo até as outras, os `loot_spots` e os altares.
  Nada ali pode pedir o Modo Guindaste, que o `DIAGONAL` e o `SPLIT` não têm (§4.4).
- **Testes:** `tests/island_builder_tests.gd` monta 100 seeds, anda de porta em porta e leva a cápsula do pouso até os nove módulos.
  `tests/expedition_check.gd` compara a ilha do host, de um convidado e de quem entra depois.

### 7.13 Armadilhas (M3.9)

O nó `TrapSync` (`scenes/traps/trap_sync.gd`), em `online_world.tscn`, põe uma armadilha em cada `trap_spots` a cada noite.
Sete são minas, e o resto se divide entre ventiladores e esteiras: hoje, com vinte lugares, são 7, 7 e 6.
Um `trap_spots` posto em outro módulo ganha a armadilha dele sem mudar o código.
A ordem sai da seed da noite (§7.12), então todo computador põe a mesma armadilha no mesmo lugar.

| Armadilha | Como avisa | O que faz |
| --- | --- | --- |
| Ventilador (`IndustrialFan`) | Por 1,4 s a lâmpada pisca e as pás aceleram com o zumbido | A cada 7 s sopra por 2,6 s até 6 m à frente, com 18 m/s² na boca e 12 m/s² no fim. Parede no meio abriga |
| Mina de mola (`SpringMine`) | O prato vermelho fica à vista, e desce por 0,15 s antes de disparar | Lança a 9 m/s para cima e 5 m/s para a frente dela. O mago tomba por 1,4 s, perde o chapéu e solta o que carregava. Arma de novo 4 s depois |
| Esteira (`Conveyor`) | O motor zumbe e as setas correm para onde ela leva | Leva a 6,5 m/s, sem parar: quem anda (5,2 m/s) não a vence, e quem corre (8,2 m/s) sobe por ela |

- **Nunca mata:** toda armadilha aponta o `-Z` para o meio do módulo (`TrapSync.into_the_room()`), então nenhuma joga alguém por uma porta que dá para o céu.
- **Quem move o quê:** cada computador move os próprios magos e todo chapéu ou barba solta que mostra, e o host move o resto.
  O vento do ventilador e o das nuvens da Ventania (§7.11) passam pelo mesmo `WindPush.blow()` (`scenes/world/wind_push.gd`), que também pergunta se uma parede abriga.
  Um inimigo também: a mina o derruba e o vento o leva.
  Só o host decide quando a mina dispara. O estado dela vai no `share_places` (§7.5), e o tombo do mago vai como o das magias (§7.2).
- **Pisar na mina por trás:** ela deixa de ser sólida quando o prato desce e volta quase 1 s depois do disparo, para o mago voar por cima dela.
- **Mina fora do lugar:** ela fica onde o Ímã a largou até a noite seguinte. Se cair da ilha, volta para o lugar dela.
- **Som:** o vento e o motor são do próprio nó, em laço. A mola toca em todos com a legenda "Mina de mola".

| RPC (`TrapSync`) | Direção e modo | Parâmetros | Quando | Validação |
| --- | --- | --- | --- | --- |
| `share_beat` | host→cliente, `reliable` | `beat_s: float` (a hora do ciclo dos ventiladores e da travessia, §4.5) | A cada 2 s | Só o host pode chamar |

`tests/traps_check.gd` põe um convidado, uma peça de loot e os chapéus em cada armadilha, com dois jogos no mesmo PC.
`tests/magnet_check.gd` puxa uma mina, `tests/local_training_check.gd` põe P1 e P2 em cada armadilha no treino, e `tests/island_module_tests.gd` confere que há caminho em volta delas e que nenhuma mexe no loot antes de o grupo chegar.

### 7.14 Placas de peso e gangorra (M3.10)

O nó `PuzzleSync` (`scenes/traps/puzzle_sync.gd`), em `online_world.tscn`, põe a porta, a gangorra e o altar elevado nos lugares que a ilha da noite tem para eles (§3).
Ele fica antes do `GrimoireSync`, que precisa achar o altar.
Só o host pesa, conta o tempo e arremessa.

| Peça | Como funciona |
| --- | --- |
| `WeightPlateDoor` | Fecha a única porta do escritório do cofre. Abre com peso nas duas placas de fora ao mesmo tempo. Quando alguém sai de cima, a lâmpada pisca, a porta apita cada vez mais agudo e fecha em 4 s |
| Placa de dentro | É a saída, e abre sozinha com um mago em cima. Ninguém fica preso, nem quem joga só |
| `LaunchSeesaw` | Peso na ponta alta arremessa quem está na baixa até o altar elevado, com o chapéu voando e o que tiver nas mãos. A tábua volta 1,2 s depois, se a ponta alta estiver livre |
| Altar elevado | Um `SpellAltar` como os outros, com o Ímã Caótico (§7.7) |

- **Quanto pesa:** o `WeightPad` soma o que está em cima. Um mago ou um inimigo vale 60 kg, e cada peça vale o peso que faz no cesto (`weight_kg`, §4).
  Com 30 kg ou mais a placa desce: um mago, uma peça de duas mãos ou leves empilhadas até somar isso.
  O que está nas mãos ou no gancho não conta. O gatilho da mina de mola é o mesmo `WeightPad` (§7.13).
- **Dois jogadores bastam:** os dois abrem a porta pelas placas e têm 4 s para passar.
  Loot pesado numa placa libera um deles, e nas duas deixa a porta aberta.
- **Nunca esmaga nem mata:** a folha sobe de novo se há alguém embaixo dela.
  O arremesso é um tombo de 1,4 s com o vento de sempre, e o teto das caixas é largo o bastante para parar em cima dele.
- **O arremesso:** o host calcula, para cada corpo, a velocidade que o leva de onde está até 1,35 m do altar, subindo a 14 m/s.
  O mago tombado perde velocidade no ar e uma caixa não, então cada um tem a sua conta.
  O livro sai das mãos no mesmo instante e chega ao lado de quem voou.
- **Sozinho no treino:** quem está na ponta baixa arremessa uma peça pesada na alta e voa.
- **`Shutter`:** é a folha que sobe e desce, a mesma da `PowerDoor` (§12.1). Cada computador move a dele.
- **Som:** "Placa de peso", "Porta fechando" e "Gangorra" têm legenda (§5.2).

| RPC (`PuzzleSync`) | Direção e modo | Parâmetros | Quando | Validação |
| --- | --- | --- | --- | --- |
| `share_door` | host→cliente, `reliable` | `pressed: int` (um bit por placa que está embaixo, a de dentro é o 3º), `left_s: float` (segundos até fechar) | Uma placa desce ou sobe, a porta fecha ou alguém entra na arena | Só o host pode chamar |
| `share_seesaw` | host→cliente, `reliable` | `is_tipped: bool` (a ponta alta está embaixo) | A tábua vira ou alguém entra na arena | Só o host pode chamar |

`tests/puzzles_check.gd` joga os dois desafios com dois jogos no mesmo PC, em duas noites, e confere quem entra no meio.
`tests/local_training_check.gd` faz o mesmo no treino com um e com dois jogadores.
`tests/island_module_tests.gd` confere, em cada módulo, que há lugar para as placas e que nenhuma armadilha as alcança.

### 7.15 Inimigos (M3.6 a M3.8)

Todo inimigo é uma cena derivada de `base_enemy.tscn` (`BaseEnemy`), com um `EnemyData` próprio.
O host os move, e cada convidado os mostra pelas fotos que recebe, como as caixas (§7.5).
O nó `EnemySync` (`scenes/enemies/enemy_sync.gd`), de `online_world.tscn`, cria, manda e tira todos.
O nó `NightEnemies` (`scenes/enemies/night_enemies.gd`) põe na ilha, a cada noite, dois pombos, um Fiscal e um Manequim, e na saída da vassoura os que a rota acrescenta (§7.11), com `EnemySync.add(kind, place)`, e a Sombra de Fenda quando o relógio da raid zera.
Os lugares saem da seed da ilha (§7.12), então mudam com ela quando o grupo escolhe a Expedição Diária: os pombos em ninhos, o Fiscal ao lado de um altar, o Manequim na câmara fria, e nenhum no estacionamento, onde o grupo pousa.
Todo computador põe os ninhos (`pigeon_nest.tscn`) nos mesmos lugares, e só o host cria os inimigos.

| RPC (`EnemySync`) | Direção e modo | Parâmetros | Quando | Validação |
| --- | --- | --- | --- | --- |
| `share_enemies` | host→cliente, `unreliable`, 30 Hz | `time: float`, `places: Dictionary[int, PackedByteArray]` (o `BodySnapshot` de cada inimigo, pelo número dele; em `flags`, o estado nos 3 bits de baixo, a posição da cena em `EnemySync.KINDS` nos 4 seguintes e, nos 9 de cima, o que só aquele inimigo tem a dizer) | Sempre, para quem está na arena | Só o host pode chamar. Foto mais velha que a última é ignorada |

- **Quem entra e quem sai:** cada mensagem traz todos os inimigos.
  O convidado cria os que não conhece e tira os que faltam, então quem entra no meio da noite não precisa de outra mensagem.
- **Um inimigo novo** é uma cena derivada, um `.tres` e uma linha em `EnemySync.KINDS`, na ordem de `EnemySync.Kind`.
  Ele sobrescreve `_act()` para o que faz em `CHASE` e `ATTACK`, os dois estados em que a base nunca entra, e `_move()` se não anda no chão.
  O que mais os convidados precisam saber dele vai por `_flags()` e volta por `_hear_flags()`.
  A pose é de um `EnemyVisual`, que lê só o estado e a velocidade e desenha o modelo inteiro em uma chamada.
  Quem procura um tipo de inimigo de dentro da cena dele usa um grupo, não o `class_name`: um script que cita a si mesmo, numa cena que outro script carrega com `preload`, prende todos os recursos do jogo ao fechar.

| Estado | O que faz | Sai quando |
| --- | --- | --- |
| `IDLE` | Fica parado | Depois de `idle_s`, para `PATROL` |
| `PATROL` | Vai a `patrol_mps` até um lugar sorteado a até `patrol_m` do seu posto | Chega ou passa de `give_up_s`, para `IDLE` |
| `INVESTIGATE` | Vai até o último ruído que ouviu, mais depressa quanto mais alto, de `patrol_mps` a `hurry_mps` | Igual a `PATROL` |
| `CHASE`, `ATTACK` | De cada inimigo. Neles não ouve nada, a não ser o que cada um diz abaixo | De cada inimigo |
| `STUNNED` | Não anda nem ouve | Acaba o tempo e ele está no chão, para `IDLE` |

**Pombo Mutante** (`variants/pigeon.tscn`, `is_small`). O posto dele é o ninho.

- **O que rouba:** chapéu ou barba solta, e loot com `is_shiny` que algum mago já teve nas mãos naquela noite, parado e à vista a até 14 m.
  O loot em que ninguém tocou fica onde está, senão a ilha estaria saqueada antes de o grupo chegar.
  Nada sai das mãos nem do cesto de ninguém.
- **`CHASE`** é o rasante, e **`ATTACK`** é ter algo nas garras: leva para o ninho e fica sentado em cima.
- **Solta o que tem** com Empurrão ou Levitação, com algo arremessado nele a mais de 4 m/s, com a torrada, com a Buzina Arcana (e foge dela) e com a galinha de corda (e vai até ela).
  Quem sobe até o ninho pega a peça com a mesma tecla de sempre.
  Depois disso ele não rouba nada por 6 s, ou 10 s com a buzina.
- **Nas garras, em rede:** o loot vai com as caixas (§7.5).
  Cada computador tem a sua cópia do chapéu solto, então os `flags` do pombo dizem só de quem é a peça (1 e 2 são o chapéu e a barba do primeiro mago, 3 e 4 os do segundo), e cada computador prende a sua.
- **Por onde voa:** `EnemySync/Air` (`FlightPath`) é um segundo mapa de navegação, com 3,4 m livres de altura, e o pombo voa a 2 m do chão dele.
  Ele sobe ou desce só nas duas pontas do caminho, e vai direto quando nada atrapalha.
- **Ninhos:** só os `nest_spots` a até 3 m do chão, seis em cada ilha, porque os outros ficam nos telhados, aonde nem o Empurrão nem a escalada chegam.

**Fiscal da Guilda** (`variants/inspector.tscn`).

- **Quem ele persegue:** quem está à vista dele, a até 14 m e num cone de 120°, com o Grimório ou com uma peça de 60 moedas ou mais nas mãos.
  Sentado na vassoura ninguém é perseguido.
- **`CHASE`:** corre a 5,8 m/s, mais do que quem anda (5,2) e menos do que quem corre (8,2).
  Desiste 3 s depois de perder alguém de vista, ou quando a pessoa solta o que tinha, e vai olhar onde a viu.
- **`ATTACK`:** ergue o carimbo por 0,55 s. Quem ainda está a até 2,1 m com aquilo nas mãos tomba, e o que segurava voa.
  Depois ele preenche o formulário por 6 s e não persegue ninguém.
- **Ruído:** vai atrás de qualquer um, como todo inimigo, menos durante a perseguição. Só a galinha de corda o tira dela.

**Manequim de Vitrine** (`variants/mannequin.tscn`).

- **O que o congela:** os olhos de um mago, qualquer um, pela conta de `HeadSight.sees()`: a até 35 m, dentro de um cone de 100° para onde a cabeça aponta e sem nada opaco no caminho.
  Basta ver os pés, o meio ou a cabeça dele.
  A câmera não entra na conta, então olhar para ele com as costas viradas não adianta.
  Quem está no chão, caído ou fora do jogo não vê nada.
  Parado assim, nem o vento de um ventilador o leva.
- **Sem ninguém olhando**, ele vai a 7 m/s para trás de quem estiver a pé mais perto do posto dele, até 14 m.
  Um mago correndo faz 8,2 m/s e escapa. O barulho não o atrai.
- **Agarre:** a 1,2 m ele segura o mago por 0,7 s e o arremessa a 6,5 m/s para a frente e 5,5 m/s para cima, num tombo de 1,4 s sem o chapéu.
  Quem está preso não se solta virando para ele: só o olhar de um amigo o faz largar.
  Se à frente não há chão, ele joga para o lado do posto, então ninguém cai da ilha.
- **Andar de costas:** quem já vê um manequim e mantém a câmera nele anda sem tirar os olhos dele, para qualquer lado.
  Correr vira o mago para onde ele corre, e aí o manequim se solta.
- **Corpo:** só muda de pose quando anda, um passo seco a cada 85 cm, e para no meio dele.
  As seis poses (`MannequinPoses`) vêm em ordem, pelo número do passo, sempre com um pé no chão.
  Cada computador faz a pose e o som pelo caminho que vê.

**Sombra de Fenda** (`variants/rift_shadow.tscn`).

- **Quando:** em `storm_expired` (§5.3), no módulo mais longe do mago mais perto dele. Vem uma por noite.
- **Caminho:** vai em linha reta atrás de quem estiver a pé mais perto, através de parede, prateleira e piso.
  Começa a 2,2 m/s e chega a 6 m/s em 90 s, então primeiro se foge andando e no fim só correndo.
- **Luz:** a luz de uma lanterna ou de uma Torradeira Amaldiçoada acesa (`warding_lights`), até onde ela ilumina, deixa a Sombra a um quinto da velocidade. Nada a para.
  O estado `STUNNED` dela é esse, e nos outros computadores ele a encolhe e a faz tremer.
- **Quem ela pega** cai ao lado da vassoura, sem o chapéu e sem o que carregava, e ela espera 4 s antes de ir atrás do próximo.
  Quem está a bordo ela não toca: decolar é a saída.
- **Magias e armadilhas** não a tocam, e ela não ouve nada.

- **Atordoar:** `stun(seconds)`, `knock_over(launch)` e `float_up(speed, seconds)`, só no host.
  De dois tempos vale o mais longo.
  A torrada só pega quem tem `is_small`.
- **Chão:** no primeiro inimigo de cada noite, `EnemySync/Ground` (`NavigationRegion3D`) calcula no host por onde se anda na ilha, em uns 35 ms, a partir das colisões das layers 1 e 7 no grupo `enemy_ground`.
  O caminho fica a 50 cm de toda borda e de toda parede: com 1 m, os corredores de 1,5 m entre as prateleiras e três altares ficavam fora do alcance.
  Ele sobe degraus de até 7,5 cm (`agent_max_climb`), como o da rampa da doca: o pé redondo do inimigo não passa de uns 11 cm.
  Para medir isso, o `cell_height` dele e o do mapa (`navigation/3d/default_cell_height`, no `project.godot`) são de 2,5 cm, e os dois mudam juntos.
  Ventiladores, esteiras, minas e a gangorra ele contorna.
  A esteira tem um `NavigationObstacle3D` com 40 cm de folga em cada ponta, porque ela empurra de volta quem encosta na rampa.
  A mina é um corpo solto, que o cálculo não vê: quem a tira do caminho é o `NoWayForEnemies` dela, um `NavigationObstacle3D` com 65 cm para cada lado.
  Com ele ou sem ele, há noites em que um ventilador ou uma esteira fecha uma sala para quem anda.
  A porta das placas (§7.14) conta como fechada a noite toda, então nenhum inimigo entra no escritório do cofre.
  O inimigo vira a 40 cm de cada canto, porque com o 1 m padrão do `NavigationAgent3D` ele cortava a quina da passarela pelo vazio.
- **O que se move não está nesse caminho:** loot, caixas e carrinhos ele empurra para a frente, e um mago ele contorna.
  O que ele empurra não quebra, senão o barulho chamaria de volta quem o fez.
  Inimigos atravessam uns aos outros, senão dois que se cruzam em uma porta ficam presos nela.
- **Armadilhas:** a mina o arremessa e o derruba, e o vento o leva (`push`, de cada tique, como o de um mago).
  Ele pesa 60 kg nas placas e na gangorra, que o arremessa.
  Do teto das caixas ele desce pelo buraco: o `WayDown` do módulo é um `NavigationLink3D` só de ida, da beira até o chão, e onde o caminho passa por um desses ele salta (`_leap`).
- **Queda:** abaixo da altura em que tudo volta, ele reaparece no posto.
- **Sem caminho:** onde uma magia o deixa sem caminho até o posto, como na maior parte dos telhados depois de uma Troca de Lugar, ou em cima de uma estante, ele também reaparece no posto (`_is_stranded`).
  Quem anda só confere isso depois de esperar `idle_s` parado, então a magia ainda afasta o inimigo por um momento.
  O pombo voa, e confere no fim de cada voo se ficou preso no telhado (`_is_held_up`).
- **Fim da noite:** todos somem quando o grupo volta para a base. Nenhum segue a vassoura.
- **Treino no mesmo PC (§12.1):** é um host sem convidados, então ruído e inimigos funcionam igual, com um ou com dois jogadores.

`tests/enemy_sync_check.gd` joga com três jogos no mesmo PC, `tests/noise_check.gd` manda um inimigo ao altar de cada sala de três noites, com as armadilhas no lugar, e `tests/local_training_check.gd` põe um no treino, sozinho e em dupla.
`tests/pigeon_check.gd` e `tests/inspector_check.gd` conferem o que cada um faz e tudo o que se pode contra ele, `tests/mannequin_check.gd` e `tests/rift_shadow_check.gd` jogam essas duas criaturas com dois jogos, e `tests/night_enemies_check.gd` joga em rede com os que a noite põe na ilha.
Nos outros testes as noites não têm inimigos (`RoomCheck._has_night_enemies()`), senão eles roubariam os chapéus, e carimbariam e arremessariam os magos, de quem testa outra coisa.

### 7.16 Rádio Fenda FM e post-its do Barnabé (M3.11)

Duas coisas do GDD §1.2.1 que contam o jogo sem abrir tela nenhuma.
Nada delas trafega: cada computador as tira do que já sabe.

- **`RadioFenda`** (`scenes/world/radio_fenda.gd`), de `online_world.tscn`, fala pelos dois `radios` (§3), um na Ilha-Base e um no estacionamento.
  Perto deles, a até 12 m, a música do jogo toca devagar e desafinada, como em elevador.
- **A placa de cada rádio** mostra o último aviso: em casa, um dos cinco recados da A.R.C.A., um por noite, ou o da Expedição Diária quando o grupo a escolhe; na viagem, os modificadores da rota; da metade do tempo em diante, o aviso da metade; no fim, o fechamento.
- **Anúncios:** na saída da vassoura, o `announcement` de cada modificador da rota (§4), um a cada 6 s; a metade de `raid_s` (`HALFWAY`); e o último minuto da tempestade: o fechamento da loja aos 60 s, depois aos 30, aos 10 e aos 0 (`COUNTDOWN`).
  A contagem passa na frente, e o que faltava da rota vem depois dela. Voltar para casa cala o resto.
  Cada um toca o ding-dong e a voz de alto-falante para todos, onde estiverem, e vira legenda sem seta (§7.8).
  Quem entra no meio da viagem ouve os da rota ao chegar, só depois de o host contar qual é, e no último minuto encontra a contagem já na placa.
- **Modificador novo** precisa do seu `announcement`, em duas linhas curtas.
- **`StormBuildUp`** (`scenes/world/storm_build_up.gd`), de `online_world.tscn`, arma a tempestade nos últimos `storm_build_s` segundos (§4.5) e a mantém até o grupo voltar para casa.
  A luz da ilha escurece aos poucos (`MarketLight.storm`), a ambiência vira um zumbido tenso (`AudioManager.set_storm`, §5.2) e as caixas da rádio desafinam mais.
  Sai do relógio que o host já conta a todos uma vez por segundo (§5.3), e cada computador o segue entre uma conta e a outra.
  No Apagão a ilha já está mais escura que isso e não muda, e na câmara fria a luz é a dela: ali só o som avisa.
- **`PostIt`** (`scenes/world/post_it.tscn`): um papel na parede com `words`, assinado pelo Barnabé, Turma 42.
  Há dez: em cima da balança da venda (o livro com três magias do mesmo tema), na parede da repartição acima dos chapéus (o pombo), na oficina (o peso no cesto), na placa da ilha da noite (os anéis), no quiosque do estacionamento, na câmara fria (o Manequim), no estoque (a rampa da passarela), nos caixas (a gangorra), no escritório (a senha do cofre) e na doca (os botões do guindaste).
- **Custo:** as letras somem quando ficam pequenas demais para ler (§10, placas).

`tests/radio_check.gd` confere as placas, os anúncios e as legendas.
`tests/storm_build_up_check.gd` confere a luz e a ambiência do último minuto, e `tests/expedition_check.gd`, que as três cópias do jogo mostram o mesmo aviso e a mesma luz.

