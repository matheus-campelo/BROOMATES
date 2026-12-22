# DEPENDÊNCIAS — BROOMMATES

Registro vivo de tudo que o projeto usa e não escreveu. Regra: **nada entra no repo sem uma linha nesta tabela no mesmo PR** (política em `docs/CONTRACTS.md` §9).

## Versão pinada da engine

| Item | Versão exata | Origem | Observação |
| --- | --- | --- | --- |
| Godot | **4.7.2-stable** (`4.7.2.stable.official`) | godotengine.org / GitHub releases | Renderer Forward+. Pin subido de 4.5.2-stable no S0.6: a linha 4.5 atingiu **EOL em 10/12/2026** e a 4.7.2 tem suporte integral com patch maduro (4.8 recém-lançado fica para reavaliação no M3). Ganhos: Jolt Physics como padrão 3D, Direct3D 12 padrão no Windows, IKModifier3D e Shader Baker. Histórico: S0.5 subiu de 4.3 para 4.5.2 porque o GDD exige tonemap **AgX** (só existe no 4.4+). Não abrir nem salvar o projeto com outra versão: cenas `.tscn` reescritas por versão mais nova quebram o CI. Upgrade de engine é PR `chore/` próprio, com CI e playtest do M0 repetidos. Arquivos `*.uid` (novos no 4.4+) são versionados, como os `*.import`. |

## Addons e bibliotecas

Nenhum addon adotado ainda. Candidatos previstos, a decidir nos spikes indicados — não adotar antes:

| Candidato | Para quê | Decisão | Critério de adoção |
| --- | --- | --- | --- |
| GodotSteam | Steam P2P/relay, lobby e (depois) achievements | M1.6 | Build pré-compilada compatível com Godot 4.7.2-stable em Windows+Linux (confirmado na 4.24); relay funciona atrás de NAT real; **licença customizada desde a 4.20 (não é mais MIT)** — auditar os termos e travar versão corrigida antes de distribuir builds |
| Solução de VoIP (a avaliar no spike) | Voz por proximidade | M1.5 | Latência e qualidade medidas em 2 redes; se reprovar, troca-se a implementação (contingência: TwoVoip, Opus+RNNoise, sobre SteamMultiplayerPeer) — **VoIP espacial é inegociável, sem plano B Discord** |

Ao adotar, registrar aqui: nome, **versão exata**, URL de origem, licença, pasta em `addons/`, motivo e como remover (o que quebra se sair). Addon é vendorizado com a licença original; proibido baixar em tempo de build.

## Assets de terceiros e gerados por IA

Nenhum ainda. Política vigente (GDD §0.2 item 9, reversão de 22/12/2026): **não há arte humana** — arte 3D, texturas, animações, cápsula, UI e SFX são gerados por IA ou derivados de modelos gratuitos modificados por IA, com três travas:

1. **Divulgação no Steam:** conteúdo gerado por IA consumido pelo jogador é divulgado no formulário/página do Steam.
2. **Licença comercial compatível:** modelo/textura/SFX de terceiros só entra com CC0/CC-BY ou equivalente (proibido NC/ND e "free for personal use"), registrado nesta seção **antes do merge do asset** com: arquivo no repo, origem (URL), licença, data de obtenção e modificações feitas por IA.
3. **Sem IP de terceiros:** nenhum asset que imite personagem/marca reconhecível; checagem visual registrada no PR do asset.

| Arquivo | Origem (URL) | Licença | Data | Modificação por IA |
| --- | --- | --- | --- | --- |
| _(nenhum ainda)_ | | | | |
