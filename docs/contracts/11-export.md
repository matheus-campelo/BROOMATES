## 11. Export e Build

- Alvos do MVP: **Windows (D3D12) e Linux (Vulkan, x86_64) via Steam**, renderer Forward+, 60 fps (`≤16,6 ms`) 1080p em GTX 1060 (preset médio).
- **Shader Baker obrigatório (Godot 4.7.2-stable):** ligado nos dois presets, contra *shader stutter* na primeira partida em Windows e Linux.
- **Build para amigos (M1.8, revisada no M4.9b):** `tools/build/build.sh`, num clone limpo, baixa os arquivos do LFS, o Godot e os templates da versão pinada, exporta o preset do sistema em que roda (PCK fora do executável, sem `tests/` nem `tools/`), abre a cópia exportada e deixa o zip desse sistema em `builds/`. No CI, em todo PR, sai o zip do Linux.
  - O zip do Linux sai no Linux e o do Windows sai num PC com Windows, no Git Bash: só o Windows compila os shaders do Direct3D 12.
  - Exportar precisa de renderer, porque o Godot sem janela não compila shader. No Linux o script usa uma tela virtual e o Vulkan por software da Mesa (`xvfb`). No Windows, uma sessão com área de trabalho.
  - O script para se há mudança sem commit, se um export escreve `ERROR:`, se a cópia sai sem shaders compilados, se a cópia aberta escreve `ERROR:` ou `FALHA DE ASSET`, ou se ela não carrega o modelo do mago. Nenhuma suíte vê modelo que falta só no jogo exportado (`push_error` de `WizardVisual`).
  - Uma exceção: ao compilar shaders, o Godot 4.7.2 escreve `Condition "!is_inside_tree()" is true` de `get_global_transform` cinco vezes por `Label3D`. Um projeto só com um rótulo já escreve, e as cenas da cópia são as mesmas com e sem a compilação, então o script ignora essa mensagem no export.
  - Cada zip traz `LEIA-ME.txt` para quem recebe e a pasta `licencas/`, exigida pelas licenças do Godot e dos addons (`docs/DEPENDENCIES.md`).
- **Direct3D 12 no Windows (M1.8):** `rendering/rendering_device/driver.windows="d3d12"` no `project.godot`. Sem essa linha o jogo exportado abre em Vulkan, o padrão do motor nessa chave.
- **Número de versão (M1.8):** vem só de `application/config/version`, aparece no canto do menu e do lobby (`VersionLabel`) e é o que a porta da sala compara (§7). Toda build que vai para alguém tem número próprio: o script recusa um número cuja tag `v<versão>` esteja em outro commit.
- **Canal de distribuição (M1.8):** zip versionado, enquanto não houver app id próprio. Para mandar uma build:
  1. Subir `config/version` num PR, se o número atual já saiu.
  2. Rodar o script na `main` limpa, no Linux e num PC com Windows.
  3. Abrir a cópia para Windows e ver o menu com os magos.
  4. Ter a aprovação do Matheus para aquele envio.
  5. Criar o release com os dois zips, no commit que o script mostra no fim: `gh release create v<versão> builds/BROOMMATES-<versão>-*.zip --target <commit> --prerelease`. Ele guarda a cópia exata e cria a tag.
     O repositório é público, então o release também é: qualquer pessoa pode baixar os zips.
     Para só quem tem acesso de escrita ver os zips, como na 0.3.0, acrescente `--draft`.
     O rascunho não cria a tag: `git tag v<versão> <commit>` e `git push origin v<versão>`.
  6. Mandar a cada amigo o zip do sistema dele.
- **App id Steam depois do teste com amigos (decisão de 24/12/2026):** até lá o desenvolvimento usa o app de testes da Valve (480), e a build do M1.8 vai para os amigos em zip versionado, não pela Steam. Criar o app, taxa, nome provisório e busca de marca USPTO/INPI continuam decisão humana (Matheus). O que o 480 não prova está na §7.1. A **página pública** continua decisão do `M4.10`, pós-gate de diversão; demo e Early Access usam o mesmo app id. Dono do build/distribuição em cada marco: item M1.8 no `docs/PROGRESS.md` (agente executa, Matheus aprova app id/marca e cada distribuição externa).
- Build precisa ser reproduzível de clone limpo: nenhum passo manual fora do script de build do `M1.8` (revisado no `M4.9`, que acrescenta QA pré-demo e Shader Baker). Incompatibilidade de versão entre builds é detectada na conexão com mensagem clara (M1.7, §7), nunca como dessincronia silenciosa: por isso toda build distribuída precisa de um número novo.

---

