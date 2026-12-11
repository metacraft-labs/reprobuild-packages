# Reprobuild Packages

This repository owns reusable package interfaces and their source-build
recipes. Package declarations use canonical identities such as `bash` and
`curl`; the source implementation is a realization of that package, not part
of its public name.

Keep package recipes independently importable from
`packages/source/<selector>/repro.nim`. Do not add aggregate imports that make
every package part of every provider compile.

A recipe that installs a Python command writes a launcher that runs the
program's script by path, or runs `python3 -P` (or sets `PYTHONSAFEPATH=1`)
and requires `python3 >=3.11`, so the directory the command is started from
never comes first on `sys.path`. `repro lint` rejects a `-c`, `-m` or stdin
launcher without either; README.md, "Python launchers", has the rule. A
launcher that passes the caller's `PYTHONPATH` on drops its empty entries,
which stand for that directory too. An upstream entry script that starts
with `#!/usr/bin/env python3` (or `python`) is installed with
`installPythonEntry` (`packages/source/python_entry_launcher.nim`), the
standard launcher: `-P`, only the absolute `PYTHONPATH` entries, and
`PYTHONSAFEPATH=1` except for a tool that runs hooks. `repro lint` rejects
one installed any other way; README.md, "Python entry scripts", has the
rule.

Changes land on `dev`. Keep the public commit history user-facing and avoid
workspace-specific implementation details.


## Gates

`repro lint` (the managed pre-commit hook) and `repro test` (the `test`
collection in `repro.nim`) are the gates. `.github/workflows/ci.yml` runs both
on pull requests into `dev` and `stable`, with the engine the fleet pins and
the siblings in `.github/sibling-repos` at the revisions `repro.lock` pins. No
workflow runs on `agents`, so run both locally before landing there. When
`config.nims` gains a sibling, add it to the `pinned:` block of `repro.nim` and
to `.github/sibling-repos`, then run `repro lock refresh`;
`scripts/test_ci_workflow.py` fails until the three agree.
