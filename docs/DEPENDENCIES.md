# DEPENDÊNCIAS — BROOMMATES

Registro vivo de tudo que o projeto usa e não escreveu. Regra: **nada entra no repo sem uma linha nesta tabela no mesmo PR** (política em `docs/CONTRACTS.md` §9).

## Versão pinada da engine

| Item | Versão exata | Origem | Observação |
| --- | --- | --- | --- |
| Godot | **4.7.2-stable** (`4.7.2.stable.official`) | godotengine.org / GitHub releases | Renderer Forward+. Pin subido de 4.5.2-stable no S0.6: a linha 4.5 atingiu **EOL em 10/12/2026** e a 4.7.2 tem suporte integral com patch maduro (4.8 recém-lançado fica para reavaliação no M3). Ganhos: Jolt Physics como padrão 3D, Direct3D 12 padrão no Windows, IKModifier3D e Shader Baker. Histórico: S0.5 subiu de 4.3 para 4.5.2 porque o GDD exige tonemap **AgX** (só existe no 4.4+). Não abrir nem salvar o projeto com outra versão: cenas `.tscn` reescritas por versão mais nova quebram o CI. Upgrade de engine é PR `chore/` próprio, com CI e playtest do M0 repetidos. Arquivos `*.uid` (novos no 4.4+) são versionados, como os `*.import`. |
| Templates de export do Godot | a mesma, só os de release de Windows e Linux x86_64 | [release `4.7.2-stable`](https://github.com/godotengine/godot/releases/tag/4.7.2-stable) no GitHub | São o executável que vai para os amigos. `tools/build/fetch_godot.sh` baixa o editor e eles e confere o SHA-512 de cada arquivo; o CI usa o mesmo script. Ao subir a versão da engine, trocar os endereços e as somas ali. O texto de licenças do Godot (`COPYRIGHT.txt`) vai em cada zip |

## Addons e bibliotecas

### Adotados

| Addon | Versão exata | Licença | Pasta | Motivo e como remover |
| --- | --- | --- | --- | --- |
| [`goatchurchprime/two-voip-godot-4`](https://github.com/goatchurchprime/two-voip-godot-4) | `v7.0.2`, [`TwoVoIP.zip`](https://github.com/goatchurchprime/two-voip-godot-4/releases/download/v7.0.2/TwoVoIP.zip), sha256 `1c7f961802a57097f12ad41160dc830d62a3c181a7cef6cebad57eabb410551c`, 24/12/2026 (M1.5) | MIT; as bibliotecas embutidas (Opus, RNNoise, SpeexDSP e webrtc-audio-processing) são estilo BSD | `addons/twovoip/`, igual ao zip byte a byte. O zip não traz licença: `LICENSE` e `THIRD_PARTY_NOTICES.txt` vieram dos repositórios de origem e têm de ir junto na build do jogo | Voz por proximidade: microfone, limpeza de ruído, Opus e reprodução com atraso baixo. Só `scenes/voice/` usa o addon. Para trocar, apagar a pasta e reescrever `voice_microphone.gd` e `wizard_voice.gd`: sem ele as cenas de voz não abrem |
| [GodotSteam](https://codeberg.org/godotsteam/godotsteam) (GDExtension) | `4.24`, sha256 do zip `d4358888959a03f4df0c71aafbcdca8f34b8cb9d4522aa5c8454f0e9e3debbf7`, 24/12/2026 (M1.6) | MIT (`license.md` na pasta). As bibliotecas da Valve que vão junto seguem o Steamworks SDK Access Agreement (notas abaixo) | `addons/godotsteam/`, cópia sem alteração do zip. Ficaram de fora as plataformas que não são alvo (Windows e Linux de 32 bits, Linux e Android ARM64) e o plugin de editor que procura atualizações; o macOS ficou para quem desenvolve nele | Salas entre casas: relay, convite e lista de amigos, atrás de `autoload/steam_transport.gd`. Para trocar, apagar a pasta, `autoload/steam_transport.gd`, `autoload/steam_route_log.gd`, `tests/steam_invite_check.gd`, `tests/steam_guests_check.gd`, `tests/steam_route_log_check.gd` e a seção `[steam]` do `project.godot`; no `NetworkManager`, deixar só o ENet. Sem ele, só se joga na rede local |

### O que vai junto na build dos amigos (M1.8)

Cada zip leva o executável do Godot, as bibliotecas dos dois addons e, em `licencas/`, o texto de licença de cada um.

Biblioteca da Valve (`steam_api64.dll` e `libsteam_api.so`): os termos do [Steamworks SDK Access Agreement](https://partner.steamgames.com/documentation/sdk_access_agreement) foram relidos em 24/12/2026, antes da primeira build com ela, sem parecer jurídico.

- A cláusula 1.1(b) permite distribuir o que está em `redistributable_bin`, em binário, junto do jogo. São só esses dois arquivos.
- Nada no texto exige que a distribuição seja pela Steam, então o zip serve.
- A 2.2 deixa com quem distribui a responsabilidade por reclamações de terceiros; a 2.3 proíbe usar as marcas da Valve ou sugerir parceria; a 3.2 deixa a Valve encerrar a licença com um aviso.
- O zip não leva `steam_appid.txt`, que a documentação da Valve manda deixar fora do que se distribui. O número do app vem do `project.godot`.

### Candidatos

**Não adotar nenhum addon durante o M0** (manter `M0.3`/`M0.4` offline e leves). Candidatos previstos para avaliação nos marcos indicados — o **spike M1.0 (24/12/2026)** já decidiu voz, transporte Steam e interpolação, com o protótipo descartável em `tools/m1_0_spike/` e os números em `docs/CONTRACTS.md` §7; adoção/integração nos itens indicados. Reprovar a 1ª implementação de VoIP/Steam aciona a contingência dentro do orçamento reestimado do M1 (4–7 sem, `docs/PROGRESS.md`); a segunda implementação é custo orçado, não surpresa:

| Candidato | Para quê | Decisão | Critério / Nota para agentes |
| --- | --- | --- | --- |
| [`foxssake/netfox`](https://github.com/foxssake/netfox) | Interpolação de física (vassoura/itens) + predição/rollback do mago | **Não adotado no M1.0** | MIT, `v1.49.12`. Os dois métodos ficam abaixo de 0,5 m, mas a interpolação manual (cerca de 60 linhas próprias) corrigiu no máximo 0,02 m, contra 0,15 a 0,38 m do netfox, sem congelar nenhum quadro. O preço é mostrar a vassoura uns 60 ms mais atrasada. A predição do próprio mago (M1.2) não foi medida aqui: só reabrir netfox se ela precisar de rollback |
| [`Travh98/tile-run-instances-godot`](https://github.com/Travh98/tile-run-instances-godot) *(dev-only)* | Abrir 2–4 instâncias do jogo lado a lado em grade no monitor | **Não adotado no M1.1** | MIT. O editor do Godot já abre várias instâncias, com argumentos próprios para cada uma (Debug > Customize Run Instances, por exemplo `--resolution 960x540 --position 960,0`). O addon ainda pede um autoload próprio, que iria junto na build do jogo |
| [`godot-tube/tube`](https://github.com/godot-tube/tube) *(reserva)* | P2P WebRTC por código de sala (playtest atrás de NAT antes do Steam App ID) | Só se o app de testes da Valve (480) falhar no **M1.6** | MIT; não testado no M1.0. Plugável atrás da interface única do `NetworkManager` |
| [`expressobits/steam-multiplayer-peer`](https://github.com/expressobits/steam-multiplayer-peer) | Alternativa para Steam P2P (Steam Sockets via GDExtension) | **Descartado no M1.0** | MIT (`v0.2.4`). O autor pausou o projeto em dezembro de 2025 e indica o GodotSteam |
| [GodotSteam](https://codeberg.org/godotsteam/godotsteam) (GDExtension) | Steam P2P/relay e (depois) achievements | Escolhido no M1.0, **em uso desde o M1.6** | Já inclui `SteamMultiplayerPeer`. **Licença MIT**: o pacote e a tag `v4.24-gde` trazem o texto MIT puro (a nota antiga de licença customizada não se confirmou). Carrega no `4.7.2-stable` em Linux e Windows. As bibliotecas da Valve que vão no pacote seguem o [Steamworks SDK Access Agreement](https://partner.steamgames.com/documentation/sdk_access_agreement), lido em 24/12/2026 sem parecer jurídico: a cláusula 1.1 permite distribuir as de `redistributable_bin`, em binário, junto do jogo; a 2.3 não dá direito às marcas da Valve e a 2.4 proíbe engenharia reversa. Baixar ou usar o SDK já vale como aceite, e o texto não fala em guardá-las num repositório |
| [`DmitriySalnikov/godot_debug_draw_3d`](https://github.com/DmitriySalnikov/godot_debug_draw_3d) *(opcional dev-only)* | Debug visual 3D (vetores da vassoura, mola do guincho, raios de ruído, cone LOS 100° do Manequim, grafo BFS) | **M0.3 / M1.4 / M3** | Conferir arquivo `LICENSE` no repo antes de vendorizar; remover ou desabilitar em builds release |
| [`Maaack/Godot-Game-Template`](https://github.com/Maaack/Godot-Game-Template) *(opcional)* | Telas de opções (áudio, vídeo/presets gráficos, pausa) e loading assíncrono | **M4.6 / M4.8** | MIT (`v1.8.1`); extrair apenas menus de configuração/pausa se acelerar o M4 |

**Import a frio (medido no M1.0, Linux):** num projeto vazio, o primeiro import com two-voip ou com o addon Steam aborta e o segundo passa; no Windows o primeiro também cai. O jogo inteiro importa a frio sem erro com two-voip ou com GodotSteam 4.24 (3 de 3 cada), então o import único do CI continua valendo. Os dois juntos também passam, 3 de 3 (medido no M1.6, Linux).

Ao adotar, registrar aqui: nome, **versão exata**, URL de origem, licença, pasta em `addons/`, motivo e como remover (o que quebra se sair). Addon é vendorizado com a licença original; proibido baixar em tempo de build.

### Referências arquiteturais e itens explicitamente descartados

- **Estudar/adaptar padrão (NÃO importar o projeto inteiro):**
  - [`RGonzalezTech/Friendslop-Template`](https://github.com/RGonzalezTech/Friendslop-Template) (MIT, Godot 4.8): **não importar** (versão 4.8 e tipagem frouxa quebram nosso CI `untyped_declaration=2`). Adaptar apenas o padrão **`HandshakeSpawner` + `NetworkLevelRoot`** no `M1.2`/`M1.7` (cliente só recebe spawns após terminar de carregar a cena) e a interface `BaseNetworkProvider`.
  - [`jonandrewdavis/AndrooDev-Friendslop-Co-Op-Tutorial-Part-2`](https://github.com/jonandrewdavis/AndrooDev-Friendslop-Co-Op-Tutorial-Part-2) (MIT, Godot 4.6): **ignorar scripts do tutorial** (sem tipagem estrita nem autoridade real de host). Aproveitar apenas `tube`, se usado pré-Steam.
- **Explicitamente NÃO adotar como addon (evitar retrabalho de decisão):**
  - `limbonaut/limboai` — superdimensionado para 3 inimigos + 1 evento; usar FSM enxuta em GDScript no `BaseEnemy` (`M3.6`).
  - `p-lorenzo/dungeon-crawler-3d` — base pequena de usuários; nosso gerador determinístico + BFS de 10 módulos fica em ~180 linhas próprias no `M3.1`.
  - `ramokz/phantom-camera` — `ThirdPersonCamera` já implementado e testado em `M0.2` (101 linhas).

## Assets de terceiros e gerados por IA

Política vigente (GDD §0.2 item 9, reversão de 22/12/2026): **não há arte humana** — arte 3D, texturas, animações, cápsula, UI e SFX são gerados por IA ou derivados de modelos gratuitos modificados por IA, com três travas:

1. **Divulgação no Steam:** conteúdo gerado por IA consumido pelo jogador é divulgado no formulário/página do Steam.
2. **Licença comercial compatível:** modelo/textura/SFX de terceiros só entra com CC0/CC-BY ou equivalente (proibido NC/ND e "free for personal use"), registrado nesta seção **antes do merge do asset** com: arquivo no repo, origem (URL), licença, data de obtenção e modificações feitas por IA.
3. **Sem IP de terceiros:** nenhum asset que imite personagem/marca reconhecível; checagem visual registrada no PR do asset.

| Arquivo | Origem (URL) | Licença | Data | Modificação por IA |
| --- | --- | --- | --- | --- |
| `assets/models/char_wizard.glb` (+ `char_wizard_atlas_1024_p1.png` extraído no import) | Gerado por IA em pipeline próprio (regeneração guiada peça a peça, 20 especialistas, 3 ciclos de QA visual 8,03/10; sem arte humana, sem asset de terceiros, sem IP de terceiros) | Próprio do projeto (divulgação de IA no Steam) | 23/12/2026 | Geometria procedural/IA + atlas gerado por script; 17.870 tris, 12 meshes, rig 18 ossos + sockets, animações procedurais em código (`scenes/player/wizard_animations.gd`, sem binário) |
| SFX procedural (`scenes/audio/` + receitas em `data/audio/sfx_bank.tres`, sem arquivo de áudio) | Sintetizado em runtime por script próprio (`sfx_synth.gd`: senoide com sweep/wobble/harmônicos + ruído filtrado determinístico); nenhum asset de terceiros, nenhuma gravação | Próprio do projeto (divulgação de IA no Steam) | 23/12/2026; 24/12/2026 (M2.8) | 41 sons gerados por código, cada um com nome e ajustes no banco. Os 8 essenciais do M2.8: tombo (`tumble`), chapéu quicando (`hat_bounce`), buzina (`arcane_horn`), impacto frágil (`fragile_impact`), mola (`spring`), transcrição (`spell_copy`), salto (`jump`) e pouso (`land`). O M2.8 manteve a síntese; assar em OGG a −16 LUFS (CONTRACTS §10) fica para o passe final (M4.7) |
| `tests/voice_sample.wav` (só em teste, ninguém ouve no jogo) | Frase falada por voz sintética, gerada com o Piper e a voz [`pt_BR-faber-medium`](https://huggingface.co/rhasspy/piper-voices/tree/main/pt/pt_BR/faber/medium) | CC0 (conjunto de dados da voz, segundo o `MODEL_CARD` dela) | 24/12/2026 | Texto próprio do projeto; 1,66 s, mono, 22.050 Hz |
| `assets/icons/signal_*.svg` (oito ícones da roda de sinais) e a corneta de bolso (`scenes/player/pocket_horn.tscn`) | Ícones desenhados por IA direto em SVG; corneta montada com as malhas primitivas do Godot. Nenhum asset de terceiros | Próprio do projeto (divulgação de IA no Steam) | 24/12/2026 (M2.13) | SVG de 128 px, branco com contorno escuro, para o jogo pintar por cima |
| `assets/materials/palette_atlas.png` | Desenhado por script próprio (`tools/palette/make_palette_atlas.gd`) a partir dos tons da `docs/ART_DIRECTION.md` §2; nenhum asset de terceiros | Próprio do projeto (divulgação de IA no Steam) | 24/12/2026 | Cores e margens definidas por IA; 512×512, 16 tons em 3 faixas |
| Enfeites do Golden Corner (`scenes/world/dock.tscn`, `village_green.tscn`, `market_dressing.tscn`, `grass_tuft.tscn`, `ivy.tscn`), céu com nuvens (`assets/environments/open_sky.gdshader`, `cloud_noise.tres`), materiais `wood_honey*`, `neon_*`, `window_glow` e `ground_noise`, e as imagens de `docs/golden_corner/` | Cenas montadas por IA com as malhas primitivas do Godot; ruído gerado pelo próprio Godot; imagens tiradas do jogo. Nenhum asset de terceiros | Próprio do projeto (divulgação de IA no Steam) | 25/12/2026 (M2.7e) | Sem arquivo de malha ou textura: o ruído nasce de `FastNoiseLite` ao carregar |
