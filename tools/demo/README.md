# Diretores de demo (NÃO são testes)

Roteiros de vídeo do M0 (movie maker 30 fps). Movidos de `tests/` na
Operação Nota 10 (Onda 1): têm **zero asserts** e terminam com `quit(0)`
incondicional — sempre "verdes", mesmo se nada funcionar. Nunca citar
como prova de regressão; a prova é `tests/` + CI.

- `m0_nota10_demo_director.gd` — vídeo FINAL do M0 Nota 10 (Onda 4,
  ~56 s): spawn olhando a vassoura, P1+P2 a pé, carry+cesto, embarque
  E/Enter, campainha, 3 anéis do objetivo, chapéu na curva turbo, pouso
  duro/tombo coletivo, idle vivo. Saída: `BROOMMATES_M0_nota10.mp4`.
- `m0_demo_director.gd` — loop completo do M0 (~55 s).
- `anim_life_demo_director.gd` — passe de vida da animação (M0.5).
- `carry_fix_demo_director.gd` — clipe da âncora do carry (órbita 360°).

Uso (exemplo, a partir da raiz do projeto):

```sh
godot --headless --path . --script res://tools/demo/m0_demo_director.gd
# para gravar: adicionar --write-movie <saida>.avi --fixed-fps 30
```

Os três duplicam o piloto (`_walk_to/_face/_tap/_release_all` + controle
de altitude); extrair um piloto compartilhado fica para quando um quarto
diretor aparecer — não é gate de qualidade do M0.
