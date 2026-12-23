# DEPENDÊNCIAS — BROOMMATES

Registro vivo de tudo que o projeto usa e não escreveu. Regra: **nada entra no repo sem uma linha nesta tabela no mesmo PR** (política em `docs/CONTRACTS.md` §9).

## Versão pinada da engine

| Item | Versão exata | Origem | Observação |
| --- | --- | --- | --- |
| Godot | **4.7.2-stable** (`4.7.2.stable.official`) | godotengine.org / GitHub releases | Renderer Forward+. Pin subido de 4.5.2-stable no S0.6: a linha 4.5 atingiu **EOL em 10/12/2026** e a 4.7.2 tem suporte integral com patch maduro (4.8 recém-lançado fica para reavaliação no M3). Ganhos: Jolt Physics como padrão 3D, Direct3D 12 padrão no Windows, IKModifier3D e Shader Baker. Histórico: S0.5 subiu de 4.3 para 4.5.2 porque o GDD exige tonemap **AgX** (só existe no 4.4+). Não abrir nem salvar o projeto com outra versão: cenas `.tscn` reescritas por versão mais nova quebram o CI. Upgrade de engine é PR `chore/` próprio, com CI e playtest do M0 repetidos. Arquivos `*.uid` (novos no 4.4+) são versionados, como os `*.import`. |

## Addons e bibliotecas

Nenhum addon adotado ainda — **não adotar nenhum addon durante o M0** (manter `M0.3`/`M0.4` offline e leves). Candidatos previstos para avaliação nos marcos indicados — **spike cedo no M1.0** (decisão registrada), adoção/integração nos itens indicados. Reprovar a 1ª implementação de VoIP/Steam aciona a contingência dentro do orçamento reestimado do M1 (4–7 sem, `docs/PROGRESS.md`); a segunda implementação é custo orçado, não surpresa:

| Candidato | Para quê | Decisão | Critério / Nota para agentes |
| --- | --- | --- | --- |
| [`goatchurchprime/two-voip-godot-4`](https://github.com/goatchurchprime/two-voip-godot-4) | Voz por proximidade (Opus + RNNoise + WebRTC conditioning + RMS) | Spike **M1.0**, adoção **M1.5** | **Candidato primário (MIT, `v7.0.2`).** Spike responde: signaling, NAT simétrico, convivência com transporte Steam/relay, latência ≤300 ms e inteligibilidade a 2/10/25 m (limiares no gate M1). Ir direto nele em vez de VoIP cru em GDScript: `TwoVoipMic`/`TwoVoipSpeaker` plugam em `AudioStreamPlayer3D` e expõem atividade/RMS para vibrar barba/chapéu. **VoIP espacial é inegociável, sem plano B Discord** |
| [`foxssake/netfox`](https://github.com/foxssake/netfox) | Interpolação de física (vassoura/itens) + predição/rollback do mago | Decisão no spike **M1.0**, integração **M1.2 / M1.3** | MIT, `v1.49.12`, GDScript puro (`TickInterpolator` + `NetworkRollback`). Decidir netfox × interpolação manual no spike, com a vassoura+passageiro sob latência/perda simuladas — é a decisão arquitetural central, não detalhe do M1.3 |
| `tile-run-instances` *(dev-only)* | Abrir 2–4 instâncias do jogo lado a lado em grade no monitor | **M1.1** | MIT (origem: `AndrooDev-Friendslop-Co-Op-Tutorial-Part-2/addons/tile-run-instances`); apenas editor/dev, zero impacto no build final |
| [`godot-tube/tube`](https://github.com/godot-tube/tube) *(opcional pré-Steam)* | P2P WebRTC por código de sala (playtest atrás de NAT antes do Steam App ID) | **M1.0–M1.5** (só se o app id atrasar) | MIT; plugável atrás da interface única do `NetworkManager` até entrar Steam P2P no `M1.6`. Não substitui o app id: decisão humana do Matheus é pré-requisito do spike M1.0 |
| [`expressobits/steam-multiplayer-peer`](https://github.com/expressobits/steam-multiplayer-peer) | Alternativa 100% MIT para Steam P2P (Steam Sockets via GDExtension) | Spike **M1.0**, adoção **M1.6** | MIT (`v0.2.4`); testar compatibilidade no `4.7.2-stable` no spike M1.0 e decidir entre ele e GodotSteam ali — o M1.6 integra, não descobre |
| GodotSteam | Steam P2P/relay, lobby e (depois) achievements | Spike **M1.0**, adoção **M1.6** | Build pré-compilada compatível com `4.7.2-stable` em Windows+Linux (confirmado na 4.24); relay atrás de NAT real; **licença customizada desde a 4.20 (não é mais MIT)** — auditar termos e travar versão **no spike M1.0**, antes de qualquer build distribuída (M1.8) |
| [`DmitriySalnikov/godot_debug_draw_3d`](https://github.com/DmitriySalnikov/godot_debug_draw_3d) *(opcional dev-only)* | Debug visual 3D (vetores da vassoura, mola do guincho, raios de ruído, cone LOS 100° do Manequim, grafo BFS) | **M0.3 / M1.4 / M3** | Conferir arquivo `LICENSE` no repo antes de vendorizar; remover ou desabilitar em builds release |
| [`Maaack/Godot-Game-Template`](https://github.com/Maaack/Godot-Game-Template) *(opcional)* | Telas de opções (áudio, vídeo/presets gráficos, pausa) e loading assíncrono | **M4.6 / M4.8** | MIT (`v1.8.1`); extrair apenas menus de configuração/pausa se acelerar o M4 |

Ao adotar, registrar aqui: nome, **versão exata**, URL de origem, licença, pasta em `addons/`, motivo e como remover (o que quebra se sair). Addon é vendorizado com a licença original; proibido baixar em tempo de build.

### Referências arquiteturais e itens explicitamente descartados

- **Estudar/adaptar padrão (NÃO importar o projeto inteiro):**
  - [`RGonzalezTech/Friendslop-Template`](https://github.com/RGonzalezTech/Friendslop-Template) (MIT, Godot 4.8): **não importar** (versão 4.8 e tipagem frouxa quebram nosso CI `untyped_declaration=2`). Adaptar apenas o padrão **`HandshakeSpawner` + `NetworkLevelRoot`** no `M1.2`/`M1.7` (cliente só recebe spawns após terminar de carregar a cena) e a interface `BaseNetworkProvider`.
  - [`jonandrewdavis/AndrooDev-Friendslop-Co-Op-Tutorial-Part-2`](https://github.com/jonandrewdavis/AndrooDev-Friendslop-Co-Op-Tutorial-Part-2) (MIT, Godot 4.6): **ignorar scripts do tutorial** (sem tipagem estrita nem autoridade real de host). Aproveitar apenas `tile-run-instances` (e `tube`, se usado pré-Steam).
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
| SFX procedural (`scenes/audio/` + receitas em `data/audio/sfx_bank.tres`, sem arquivo de áudio) | Sintetizado em runtime por script próprio (`sfx_synth.gd`: senoide com sweep/wobble/harmônicos + ruído filtrado determinístico); nenhum asset de terceiros, nenhuma gravação | Próprio do projeto (divulgação de IA no Steam) | 23/12/2026 | 15 sons nucleares gerados por código (passos, pulo, pouso, tombo, chapéu/barba, agarrar, arremessar, embarcar, turbo em loop, anel, âncora, abismo); desvio consciente do CONTRACTS §10 (OGG em `assets/audio/`, −16 LUFS): sem binário até o passe de mixagem M2.8 decidir manter síntese ou assar em OGG |
