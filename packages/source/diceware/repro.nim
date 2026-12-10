## diceware, a passphrase generator that picks words from word lists with
## a cryptographically secure random source, from its PyPI source
## distribution.
##
## The fetch pins the 1.0.1 sdist. Its SHA-256 is the digest PyPI publishes
## for the file, and the same digest was computed over the bytes downloaded
## on 2026-12-10. The sdist matches the upstream tag `v1.0.1`.
## License: GPL-3.0-or-later.
##
## The project is pure Python and needs only the standard library at run
## time. Like the catalog's other pure-Python recipes, this one copies the
## package tree into the module root: the `diceware` package with its 11
## word lists in `diceware/wordlists`, which is exactly what upstream's
## setuptools configuration installs (packages `diceware` and
## `diceware.wordlists`, package data `*.txt` and `*.asc`). Running
## setuptools itself is not an option with the catalog's inputs: the
## `python-setuptools` module root carries no distribution metadata, so
## setuptools cannot find its own commands and setup keywords, falls back
## to distutils' `build_py`, and leaves the word lists out. The `diceware`
## command is a small sh launcher, the equivalent of the console script a
## wheel install writes: it puts the module root on PYTHONPATH and calls
## `diceware:main`. Upstream's man page is installed too, and the build
## ends by checking that the launcher reports version 1.0.1.
##
## Nixpkgs builds `python3Packages.diceware` with setuptools and has no
## build options. It applies part of upstream commit 77d9860, which sets
## the program name for Python 3.14's argparse; the catalog's Python is
## 3.13, where the default name is already right, so the recipe does not
## carry it. Nixpkgs also lists setuptools as a run-time dependency, which
## 1.0.1 no longer imports (its random sources are listed in
## `diceware/__about__.py`, not loaded through entry points), and it
## installs no man page. It byte-compiles the modules; this recipe does not,
## like the catalog's other pure-Python module recipes. Spack has no
## diceware package.
##
## Built in the cloud sandbox (V2): a path-mode build, after which
## `diceware --version` printed `diceware 1.0.1` and `diceware -n 4` ran
## from the install tree.

import repro_project_dsl

const
  DicewareVersion* = "1.0.1"
  DicewareSourceUrl* =
    "https://files.pythonhosted.org/packages/8b/ba/" &
      "db6c087f044f6a753a85c0d8b25848122018ced2130061298c0c08940a54/" &
      "diceware-" & DicewareVersion & ".tar.gz"
  DicewareSourceSha256* =
    "54b690809f0c56ab3085a18e15a0c3804d4a0d127f38aef0b5cf5f859d0f6639"
  DicewareSourceRepository* = "https://github.com/ulif/diceware"
  DicewareModuleRoot* = "share/python-modules"
  DicewareNativeBuildDeps* = [
    "python3",
    "sh",
    "mkdir",
    "cp",
    "chmod",
  ]
  DicewareRuntimeDeps* = [
    "python3",
  ]

package dicewareSource:
  versions:
    "1.0.1":
      sourceRevision = DicewareVersion
      sourceUrl = DicewareSourceUrl
      sourceRepository = DicewareSourceRepository

  fetch:
    url: DicewareSourceUrl
    sha256: DicewareSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    ## Runs the installed launcher once as the build's last step.
    "python3"
    "sh"
    "mkdir"
    "cp"
    "chmod"

  buildDeps:
    discard

  executable diceware:
    build:
      shell "mkdir -p $out/bin $out/share/man/man1 $out/" & DicewareModuleRoot
      shell "cp -a $extracted/diceware $out/" & DicewareModuleRoot & "/"
      shell "test -f $out/" & DicewareModuleRoot & "/diceware/__init__.py && " &
        "test -f $out/" & DicewareModuleRoot & "/diceware/wordlists/wordlist_en_eff.txt || " &
        "{ echo 'diceware or its default word list was not installed' >&2; exit 1; }"
      shell "cp $extracted/diceware.1 $out/share/man/man1/diceware.1"
      shell "printf '#!/bin/sh\\nprefix=$(CDPATH= cd -- \"$(dirname -- \"$0\")/..\" && pwd)\\n" &
        "PYTHONPATH=\"$prefix/" & DicewareModuleRoot & "${PYTHONPATH:+:$PYTHONPATH}\" " &
        "exec python3 -c \"import sys; del sys.argv[0]; " &
        "from diceware import main; sys.exit(main())\" \"$0\" \"$@\"\\n' " &
        "> $out/bin/diceware"
      shell "chmod +x $out/bin/diceware"
      shell "case \"$(PYTHONDONTWRITEBYTECODE=1 sh $out/bin/diceware --version)\" in " &
        "'diceware " & DicewareVersion & "'*) ;; " &
        "*) echo 'diceware --version does not report " & DicewareVersion &
        "' >&2; exit 1 ;; esac"

  runtimeDeps:
    "python3"
