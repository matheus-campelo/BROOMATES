# DEPENDÊNCIAS — BROOMMATES

Registro vivo de tudo que o projeto usa e não escreveu. Regra: **nada entra no repo sem uma linha nesta tabela no mesmo PR** (política em `docs/CONTRACTS.md` §9).

## Versão pinada da engine

| Item | Versão exata | Origem | Observação |
| --- | --- | --- | --- |
| Godot | **4.5.2-stable** (`4.5.2.stable.official`) | godotengine.org / GitHub releases | Renderer Forward+. Pin subido de 4.3-stable no S0.5 porque o GDD exige tonemap **AgX**, que só existe no Godot 4.4+ (4.3 só tem Linear/Reinhard/Filmic/ACES); 4.4+ também traz Jolt Physics embutido. Não abrir nem salvar o projeto com outra versão: cenas `.tscn` reescritas por versão mais nova quebram o CI. Upgrade de engine é PR `chore/` próprio, com CI e playtest do M0 repetidos. Arquivos `*.uid` (novos no 4.4+) são versionados, como os `*.import`. |

## Addons e bibliotecas

Nenhum addon adotado ainda. Candidatos previstos, a decidir nos spikes indicados — não adotar antes:

| Candidato | Para quê | Decisão | Critério de adoção |
| --- | --- | --- | --- |
| GodotSteam | Steam P2P/relay, lobby e (depois) achievements | M1.6 | Build pré-compilada compatível com Godot 4.5.2-stable em Windows+Linux; relay funciona atrás de NAT real; licença MIT registrada |
| Solução de VoIP (a avaliar no spike) | Voz por proximidade | M1.5 | Latência e qualidade medidas em 2 redes; se reprovar, corta-se a mecânica e assume-se Discord (sem segunda lib de voz) |

Ao adotar, registrar aqui: nome, **versão exata**, URL de origem, licença, pasta em `addons/`, motivo e como remover (o que quebra se sair). Addon é vendorizado com a licença original; proibido baixar em tempo de build.

## Assets de terceiros

Nenhum ainda. Modelo, áudio ou fonte de terceiros só entra com origem e licença registradas nesta seção; sem licença clara (CC0/CC-BY/MIT ou compra com recibo), não entra.
