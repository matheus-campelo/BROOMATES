## 6. Protocolo de Testes Automatizados (CI)

Each suite carries its own green line (`# green:` on the extends line).
`tests/run_suites.sh` finds the suites from the files and is not a list to edit.
A suite file with no green line fails the runner, so none is skipped.
`# seconds: N` on the same line is how long the suite takes on GitHub: the parts of the whole set are evened out by it, and a suite without it counts as 30.
Lógica pura entra em `res://tests/run_tests.gd`.

`tools/check.sh` is the one way to run a check on a computer.
It brings Godot and the import, and asks a shared computer's line for what the run was measured to use.
Suites of one game run up to four side by side; a suite that opens a group of games runs with nothing beside it.
Several calls may run at once, each in a place of its own:

```bash
tools/check.sh suites tests/gale_check.gd tests/radio_check.gd
tools/check.sh scripts scenes/world/route.gd
tools/check.sh pictures <folder> tools/pictures/main_views.gd <other shots.gd>
tools/check.sh draw-calls
tools/check.sh import
```

Pictures need the real renderer, which here is software Vulkan: a start of the game costs about 3.5 GB and most of the time.
So every picture of a change comes from one call: one script that extends `PictureShots` for each subject, one `save()` for each view.

An import is kept in `~/.cache/broommates` under a fingerprint of all that it reads (`tools/build/import_key.py`), and any checkout with the same files copies it.
Each suite gets a `user://` folder of its own and must open its rooms on a free port (`RoomCheck._port`), never a fixed one, because others run beside it.

O script deve encerrar com `quit(0)` em sucesso ou `quit(1)` em qualquer falha de asserção.

### Reference loops between scripts

Scripts under `scenes/`, `autoload/` and `data/` must not name each other in a loop.
`tests/script_cycles_suite.gd` follows `class_name` words and `preload`, `load` and `extends` paths, and lists the loops it finds.
It fails on a new loop, on a script that joins one, and on a line of `tests/script_cycles_baseline.txt` that no longer matches a loop.
Change a baseline line only to the smaller loop the suite prints, never to add a script.
An edit that links two scripts already in the same loop passes the suite.

Gates de playtest e critérios nota-10 **não** vivem aqui: a fonte única de limiares, amostras e ações de no-go é `docs/PROGRESS.md` §"Gates mensuráveis" e §"Critérios nota-10 por ponto". Este documento guarda só os contratos técnicos que os gates medem.

---

