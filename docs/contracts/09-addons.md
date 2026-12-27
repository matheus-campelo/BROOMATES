## 9. Addons e Dependências Externas

Política completa e registro vivo em [`docs/DEPENDENCIES.md`](../DEPENDENCIES.md). Resumo obrigatório:

- **Nenhum addon entra sem registro** em `docs/DEPENDENCIES.md` no mesmo PR: nome, versão exata pinada, origem/URL, licença, motivo e plano de remoção.
- Addons são **vendorizados** em `addons/<nome>/` com a licença original preservada; proibido baixar dependência em tempo de build ou depender de AssetLib sem pin. A única coisa que a build baixa é o próprio Godot, com o SHA-512 conferido (`tools/build/fetch_godot.sh`).
- Vendorizados: two-voip (voz, M1.5) e GodotSteam (P2P/relay, M1.6). **VoIP espacial é inegociável (GDD v3.2 §0.2):** se a implementação falhar em rede real, troca-se a implementação dentro do orçamento reestimado do M1 (4–7 sem) — nunca se corta o recurso nem se assume Discord. Cortar inimigo dependente de microfone continua válido; cortar o VoIP, não. Não se empilham duas libs de voz ativas: a reprovada sai do repo no mesmo PR que registra a decisão em `docs/DEPENDENCIES.md`.
- CI não checa tipagem de código de terceiros em `addons/`, mas o import do projeto com o addon presente precisa passar headless.
- Assets de terceiros (modelos, áudio, fontes) seguem a mesma regra: origem e licença registradas; sem licença clara, não entra.

