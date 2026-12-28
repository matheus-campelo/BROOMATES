## 6. Protocolo de Testes Automatizados (CI)

Each suite carries its own green line (`# green:` on the extends line). `tests/run_suites.sh` finds the suites from the files and is not a list to edit. A suite file with no green line fails the runner, so none is skipped. A new suite with no `# order:` number runs after the numbered ones, by path. Lógica pura entra em `res://tests/run_tests.gd`. O workflow `.github/workflows/ci.yml` divide a lista entre máquinas que rodam ao mesmo tempo. Com o projeto já importado, para rodar todas, uma parte (a primeira de quatro) ou uma só:

```bash
GODOT=<godot> tests/run_suites.sh
GODOT=<godot> tests/run_suites.sh 0 4
godot --headless --path . --script res://tests/run_tests.gd
```

O script deve encerrar com `quit(0)` em sucesso ou `quit(1)` em qualquer falha de asserção.

### Reference loops between scripts

Scripts under `scenes/`, `autoload/` and `data/` must not name each other in a loop.
`tests/script_cycles_suite.gd` follows `class_name` words and `preload`, `load` and `extends` paths, and lists the loops it finds.
It fails on a new loop, on a script that joins one, and on a line of `tests/script_cycles_baseline.txt` that no longer matches a loop.
Change a baseline line only to the smaller loop the suite prints, never to add a script.
An edit that links two scripts already in the same loop passes the suite.

Gates de playtest e critérios nota-10 **não** vivem aqui: a fonte única de limiares, amostras e ações de no-go é `docs/PROGRESS.md` §"Gates mensuráveis" e §"Critérios nota-10 por ponto". Este documento guarda só os contratos técnicos que os gates medem.

---

