## flake8, the Python style and error checker, from the official PyPI sdist.
##
## flake8 is pure Python and gets every check from a plugin: pyflakes (`F`),
## pycodestyle (`E`, `W`) and mccabe (`C90`). It finds them through
## `importlib.metadata` entry points -- its own for `F`, `E` and `W`, mccabe's
## for `C90` -- and labels the first three with the pyflakes and pycodestyle
## distribution metadata. A tree that holds the modules but not that metadata
## starts, reports `7.5.0 ()` and checks nothing.
##
## So the build assembles one self-contained package tree under
## `share/flake8`: flake8's `src/flake8` and `flake8.egg-info`, then each
## plugin's module and metadata from the catalog's `python-pyflakes`,
## `python-pycodestyle` and `python-mccabe` recipes, whose module roots it
## asks their commands for. `bin/flake8` is a launcher that does what the
## console script `flake8 = flake8.main.cli:main` does, with the `python3` on
## PATH and that tree first on `PYTHONPATH`; plugins installed for that
## interpreter are still found after it. `PYTHONSAFEPATH` keeps a checkout
## being checked (pyflakes' own, say) from shadowing the bundled modules.
## The last step runs the launcher once and fails the build unless
## `flake8 --version` reports exactly these three plugins, at the versions
## flake8 7.5.0 requires.
##
## The assembled tree is byte-compiled at build time, as Nixpkgs and Spack
## do: a read-only store cannot get `.pyc` files written at run time.
## `SOURCE_DATE_EPOCH` makes them hash-based instead of keyed by source
## mtimes, `PYTHONHASHSEED=0` fixes the order of set constants, and `-d`
## records source paths relative to the output, so the bytecode does not
## depend on when or where the build ran.
##
## The SHA-256 below is the digest PyPI publishes for the sdist; the bytes
## downloaded on 2026-12-10 match it. Built in the cloud sandbox (V2).
##
## Prior art: Nixpkgs (`pkgs/development/python-modules/flake8`) builds the
## 7.5.0 tag with setuptools, with mccabe, pycodestyle and pyflakes as its
## dependencies and no patches. Spack's `py-flake8` (newest 7.3.0) pins the
## same three per release, and also lists setuptools as a run dependency,
## which flake8 7 no longer imports. Neither exposes build options. The
## interface is reprobuild's standard-library `flake8`
## (`nixpkgs#python3Packages.flake8`); this recipe publishes the same
## `flake8` command.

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
  Flake8Version* = "7.5.0"
  Flake8SourceUrl* =
    "https://files.pythonhosted.org/packages/9a/da/b0d00f8c4c676212284edd3cc3d371588ce0e36a349373c3a01e188b5639/flake8-7.5.0.tar.gz"
  Flake8SourceHash* =
    "0dab7566341aca0d80aa29b5812bdadf256caa6a63e6068e49ac2649918236a4"
  Flake8SourceRepository* = "https://github.com/PyCQA/flake8"
  Flake8Root* = "share/flake8"
    ## The self-contained package tree `bin/flake8` runs.
  Flake8NativeBuildDeps* = [
    "python3 >=3.11",
    "python-pyflakes >=4.1.0 <4.2.0",
    "python-pycodestyle >=2.15.0 <2.16.0",
    "python-mccabe >=0.7.0 <0.8.0",
    "sh",
    "rm",
    "mkdir",
    "cp",
    "chmod",
    "dirname",
  ]
  Flake8RuntimeDeps* = ["python3 >=3.11"]
    ## flake8 7.5.0's `python_requires`.
  Flake8VersionReport* =
    "7.5.0 (mccabe: 0.7.0, pycodestyle: 2.15.0, pyflakes: 4.1.0)"
    ## How `flake8 --version` starts when exactly the bundled plugins load:
    ## flake8's version, then each plugin as `name: version`, sorted.
  Flake8Launcher* = """#!/bin/sh
# flake8 from the catalog's source recipe: what the console script
# `flake8 = flake8.main.cli:main` does, run by the python3 on PATH with the
# package tree beside this launcher first on PYTHONPATH.
bin_dir=${0%/*}
[ "$bin_dir" = "$0" ] && bin_dir=.
root=$(CDPATH= cd -- "$bin_dir/../share/flake8" && pwd) || exit 1
PYTHONSAFEPATH=1 PYTHONPATH="$root${PYTHONPATH:+:$PYTHONPATH}" exec python3 -c 'import sys; sys.argv[0] = "flake8"; from flake8.main.cli import main; sys.exit(main())' "$@"
"""
  Flake8LauncherCommand* = writeLinesCommand(Flake8Launcher, "$out/bin/flake8")
  Flake8SelfCheck* =
    "reported=$(PYTHONPATH= COLUMNS=200 PYTHONDONTWRITEBYTECODE=1 " &
    "PYTHONNOUSERSITE=1 $out/bin/flake8 --version) && " &
    "case \"$reported\" in \"" & Flake8VersionReport & " \"*) ;; " &
    "*) printf 'flake8 --version reported: %s\\n' \"$reported\" >&2; exit 1;; esac"
    ## Runs the installed launcher with no inherited PYTHONPATH, no user
    ## site and no `.pyc` writes, on a line wide enough that argparse does
    ## not wrap the report.
  Flake8ByteCompile* =
    "SOURCE_DATE_EPOCH=315532800 PYTHONHASHSEED=0 PYTHONNOUSERSITE=1 " &
    "python3 -m compileall -q -d " & Flake8Root & " $out/" & Flake8Root
    ## Hash-based `.pyc` files that record `share/flake8/...` source paths,
    ## so two builds anywhere install the same bytes.

package flake8Source:
  versions:
    "7.5.0":
      sourceRevision = Flake8Version
      sourceUrl = Flake8SourceUrl
      sourceRepository = Flake8SourceRepository

  fetch:
    url: Flake8SourceUrl
    sha256: Flake8SourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## Byte-compiles the assembled tree and runs flake8 once, as the build's
    ## own check.
    "python3 >=3.11"
    ## The plugins, at the ranges flake8 7.5.0's `install_requires` names.
    ## Their commands print the module roots the build copies from.
    "python-pyflakes >=4.1.0 <4.2.0"
    "python-pycodestyle >=2.15.0 <2.16.0"
    "python-mccabe >=0.7.0 <0.8.0"
    "sh"
    "rm"
    "mkdir"
    "cp"
    "chmod"
    ## The library commands are scripts that run `dirname`.
    "dirname"

  executable flake8:
    build:
      shell "rm -rf $out/" & Flake8Root & " $out/bin/flake8 && mkdir -p $out/bin $out/" &
        Flake8Root
      shell "cp -a $extracted/src/flake8 $extracted/src/flake8.egg-info $out/" &
        Flake8Root & "/"
      shell "PYFLAKES_ROOT=$(python-pyflakes) && cp -a \"$PYFLAKES_ROOT/pyflakes\" " &
        "\"$PYFLAKES_ROOT/pyflakes.egg-info\" $out/" & Flake8Root & "/"
      shell "PYCODESTYLE_ROOT=$(python-pycodestyle) && cp -a " &
        "\"$PYCODESTYLE_ROOT/pycodestyle.py\" \"$PYCODESTYLE_ROOT/pycodestyle.egg-info\" $out/" &
        Flake8Root & "/"
      shell "MCCABE_ROOT=$(python-mccabe) && cp -a \"$MCCABE_ROOT/mccabe.py\" " &
        "\"$MCCABE_ROOT/mccabe.egg-info\" $out/" & Flake8Root & "/"
      shell Flake8LauncherCommand
      shell "chmod +x $out/bin/flake8"
      shell Flake8ByteCompile
      shell Flake8SelfCheck

  runtimeDeps:
    "python3 >=3.11"
