## codespell, the checker for common misspellings in source code, from the
## official PyPI sdist.
##
## codespell is pure Python with no required dependencies. The build copies
## the `codespell_lib` package -- its dictionaries under `data/` and the
## `_version.py` that setuptools-scm wrote into the sdist included -- and
## `codespell.egg-info` into `share/codespell`, then drops
## `codespell_lib/tests`, which upstream's wheel excludes too. `bin/codespell`
## is a launcher that does what the console script
## `codespell = codespell_lib:_script_main` does, with the `python3` on PATH
## and that tree first on `PYTHONPATH`. `PYTHONSAFEPATH` keeps a checkout
## being checked from shadowing the bundled modules. The last step runs the
## launcher once and fails the build unless `codespell --version` reports
## this release.
##
## Optional features, against upstream's extras: `toml` exists for Python
## older than 3.11, which lacks `tomllib`; without it codespell silently
## skips a `pyproject.toml` `[tool.codespell]` table. This recipe requires
## Python 3.11, where upstream requires 3.9, so that configuration is always
## read. `hard-encoding-detection` (`--hard-encoding-detection`) needs
## chardet, which the catalog does not package; codespell reports the
## missing module when that flag is given. Nixpkgs exposes neither extra.
##
## The tree is byte-compiled at build time, as Nixpkgs and Spack do: a
## read-only store cannot get `.pyc` files written at run time.
## `SOURCE_DATE_EPOCH` makes them hash-based instead of keyed by source
## mtimes, `PYTHONHASHSEED=0` fixes the order of set constants, and `-d`
## records source paths relative to the output, so the bytecode does not
## depend on when or where the build ran.
##
## The SHA-256 below is the digest PyPI publishes for the sdist; the bytes
## downloaded on 2026-12-10 match it. Built in the cloud sandbox (V2).
##
## Prior art: Nixpkgs (`pkgs/by-name/co/codespell`) builds the 2.4.3 tag
## with setuptools-scm, which needs a pretend version there because a tag
## archive has no `_version.py`; the sdist has one. Spack's `py-codespell`
## (newest 2.4.1) builds with setuptools and setuptools-scm and has no
## variants. Neither applies patches.

import std/[os, strutils]

import repro_project_dsl

proc writeLinesCommand(text, path: string): string =
  ## One command line that writes `text` to `path`. The engine runs each
  ## command with its completion stamp appended to the command's last line,
  ## so a multi-line command such as a heredoc would swallow the stamp.
  ## printf repeats its format for every argument; each argument is one
  ## line of `text`, shell-quoted.
  result = "printf '%s\\n'"
  for line in text.strip(leading = false, chars = {'\n'}).splitLines:
    result.add " " & quoteShell(line)
  result.add " > " & path

const
  CodespellVersion* = "2.4.3"
  CodespellSourceUrl* =
    "https://files.pythonhosted.org/packages/80/19/45e941380f69c042b43423513d201e6592346f992394347f5e7174c31407/codespell-2.4.3.tar.gz"
  CodespellSourceHash* =
    "cbe085e331227b37bb86ef8bddd08dc768c704ee9a07ca869852c093fa2793e2"
  CodespellSourceRepository* = "https://github.com/codespell-project/codespell"
  CodespellRoot* = "share/codespell"
    ## The package tree `bin/codespell` runs.
  CodespellNativeBuildDeps* = [
    "python3 >=3.11",
    "sh",
    "rm",
    "mkdir",
    "cp",
    "chmod",
  ]
  CodespellRuntimeDeps* = ["python3 >=3.11"]
    ## 3.11 rather than upstream's 3.9: `tomllib` reads `pyproject.toml`.
  CodespellVersionReport* = "2.4.3"
    ## What `codespell --version` prints.
  CodespellLauncher* = """#!/bin/sh
# codespell from the catalog's source recipe: what the console script
# `codespell = codespell_lib:_script_main` does, run by the python3 on PATH
# with the package tree beside this launcher first on PYTHONPATH.
bin_dir=${0%/*}
[ "$bin_dir" = "$0" ] && bin_dir=.
root=$(CDPATH= cd -- "$bin_dir/../share/codespell" && pwd) || exit 1
PYTHONSAFEPATH=1 PYTHONPATH="$root${PYTHONPATH:+:$PYTHONPATH}" exec python3 -c 'import sys; sys.argv[0] = "codespell"; from codespell_lib import _script_main; sys.exit(_script_main())' "$@"
"""
  CodespellLauncherCommand* = writeLinesCommand(CodespellLauncher, "$out/bin/codespell")
  CodespellSelfCheck* =
    "reported=$(PYTHONPATH= PYTHONDONTWRITEBYTECODE=1 PYTHONNOUSERSITE=1 " &
    "$out/bin/codespell --version) && test \"$reported\" = '" &
    CodespellVersionReport & "' || { printf 'codespell --version reported: %s\\n' " &
    "\"$reported\" >&2; exit 1; }"
    ## Runs the installed launcher with no inherited PYTHONPATH, no user
    ## site and no `.pyc` writes.
  CodespellByteCompile* =
    "SOURCE_DATE_EPOCH=315532800 PYTHONHASHSEED=0 PYTHONNOUSERSITE=1 " &
    "python3 -m compileall -q -d " & CodespellRoot & " $out/" & CodespellRoot
    ## Hash-based `.pyc` files that record `share/codespell/...` source
    ## paths, so two builds anywhere install the same bytes.

package codespellSource:
  versions:
    "2.4.3":
      sourceRevision = CodespellVersion
      sourceUrl = CodespellSourceUrl
      sourceRepository = CodespellSourceRepository

  fetch:
    url: CodespellSourceUrl
    sha256: CodespellSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## Byte-compiles the tree and runs codespell once, as the build's own
    ## check.
    "python3 >=3.11"
    "sh"
    "rm"
    "mkdir"
    "cp"
    "chmod"

  executable codespell:
    build:
      shell "rm -rf $out/" & CodespellRoot & " $out/bin/codespell && mkdir -p $out/bin $out/" &
        CodespellRoot
      shell "cp -a $extracted/codespell_lib $extracted/codespell.egg-info $out/" &
        CodespellRoot & "/"
      shell "rm -rf $out/" & CodespellRoot & "/codespell_lib/tests"
      shell CodespellLauncherCommand
      shell "chmod +x $out/bin/codespell"
      shell CodespellByteCompile
      shell CodespellSelfCheck

  runtimeDeps:
    "python3 >=3.11"
