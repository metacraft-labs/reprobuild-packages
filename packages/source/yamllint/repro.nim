## yamllint, the linter for YAML files, from the official PyPI sdist.
##
## yamllint is pure Python. It parses with PyYAML and reads its `ignore:`
## patterns with pathspec, so the build assembles one self-contained package
## tree under `share/yamllint`: the `yamllint` package (with its bundled
## `conf/default.yaml` and `conf/relaxed.yaml`) and `yamllint.egg-info`, then
## PyYAML's and pathspec's modules and metadata from the catalog's
## `python-pyyaml` and `python-pathspec` recipes, whose module roots it asks
## their commands for. `bin/yamllint` is a launcher that does what the
## console script `yamllint = yamllint.cli:run` does, with the `python3` on
## PATH and that tree first on `PYTHONPATH`. `PYTHONSAFEPATH` keeps a
## checkout being linted from shadowing the bundled modules. The last step
## runs the launcher once and fails the build unless `yamllint --version`
## reports this release.
##
## PyYAML comes without its optional libyaml binding (see
## `packages/source/python-pyyaml`); yamllint uses the pure-Python loader
## either way.
##
## The assembled tree is byte-compiled at build time, as Nixpkgs does: a
## read-only store cannot get `.pyc` files written at run time.
## `SOURCE_DATE_EPOCH` makes them hash-based instead of keyed by source
## mtimes, `PYTHONHASHSEED=0` fixes the order of set constants, and `-d`
## records source paths relative to the output, so the bytecode does not
## depend on when or where the build ran.
##
## The SHA-256 below is the digest PyPI publishes for the sdist; the bytes
## downloaded on 2026-12-10 match it. Built in the cloud sandbox (V2).
##
## Prior art: Nixpkgs (`pkgs/development/python-modules/yamllint`, the
## top-level `yamllint` through `toPythonApplication`) builds the 1.38.0 tag
## with setuptools, PyYAML and pathspec, no patches and no options. Spack
## has no yamllint package.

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
  YamllintVersion* = "1.38.0"
  YamllintSourceUrl* =
    "https://files.pythonhosted.org/packages/28/a0/8fc2d68e132cf918f18273fdc8a1b8432b60d75ac12fdae4b0ef5c9d2e8d/yamllint-1.38.0.tar.gz"
  YamllintSourceHash* =
    "09e5f29531daab93366bb061e76019d5e91691ef0a40328f04c927387d1d364d"
  YamllintSourceRepository* = "https://github.com/adrienverge/yamllint"
  YamllintRoot* = "share/yamllint"
    ## The self-contained package tree `bin/yamllint` runs.
  YamllintNativeBuildDeps* = [
    "python3 >=3.10",
    "python-pyyaml",
    "python-pathspec >=1.0.0",
    "sh",
    "rm",
    "mkdir",
    "cp",
    "chmod",
    "dirname",
  ]
  YamllintRuntimeDeps* = ["python3 >=3.10"]
    ## yamllint 1.38.0's `requires-python`.
  YamllintVersionReport* = "yamllint 1.38.0"
    ## What `yamllint --version` prints.
  YamllintLauncher* = """#!/bin/sh
# yamllint from the catalog's source recipe: what the console script
# `yamllint = yamllint.cli:run` does, run by the python3 on PATH with the
# package tree beside this launcher first on PYTHONPATH.
bin_dir=${0%/*}
[ "$bin_dir" = "$0" ] && bin_dir=.
root=$(CDPATH= cd -- "$bin_dir/../share/yamllint" && pwd) || exit 1
PYTHONSAFEPATH=1 PYTHONPATH="$root${PYTHONPATH:+:$PYTHONPATH}" exec python3 -c 'import sys; sys.argv[0] = "yamllint"; from yamllint.cli import run; sys.exit(run())' "$@"
"""
  YamllintLauncherCommand* = writeLinesCommand(YamllintLauncher, "$out/bin/yamllint")
  YamllintSelfCheck* =
    "reported=$(PYTHONPATH= PYTHONDONTWRITEBYTECODE=1 PYTHONNOUSERSITE=1 " &
    "$out/bin/yamllint --version) && test \"$reported\" = '" &
    YamllintVersionReport & "' || { printf 'yamllint --version reported: %s\\n' " &
    "\"$reported\" >&2; exit 1; }"
    ## Runs the installed launcher with no inherited PYTHONPATH, no user
    ## site and no `.pyc` writes. `--version` imports the CLI, and with it
    ## PyYAML and pathspec.
  YamllintByteCompile* =
    "SOURCE_DATE_EPOCH=315532800 PYTHONHASHSEED=0 PYTHONNOUSERSITE=1 " &
    "python3 -m compileall -q -d " & YamllintRoot & " $out/" & YamllintRoot
    ## Hash-based `.pyc` files that record `share/yamllint/...` source
    ## paths, so two builds anywhere install the same bytes.

package yamllintSource:
  versions:
    "1.38.0":
      sourceRevision = YamllintVersion
      sourceUrl = YamllintSourceUrl
      sourceRepository = YamllintSourceRepository

  fetch:
    url: YamllintSourceUrl
    sha256: YamllintSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## Byte-compiles the assembled tree and runs yamllint once, as the
    ## build's own check.
    "python3 >=3.10"
    ## yamllint 1.38.0 requires `pyyaml` and `pathspec >= 1.0.0`. Their
    ## commands print the module roots the build copies from.
    "python-pyyaml"
    "python-pathspec >=1.0.0"
    "sh"
    "rm"
    "mkdir"
    "cp"
    "chmod"
    ## The library commands are scripts that run `dirname`.
    "dirname"

  executable yamllint:
    build:
      shell "rm -rf $out/" & YamllintRoot & " $out/bin/yamllint && mkdir -p $out/bin $out/" &
        YamllintRoot
      shell "cp -a $extracted/yamllint $extracted/yamllint.egg-info $out/" &
        YamllintRoot & "/"
      shell "PYYAML_ROOT=$(python-pyyaml) && cp -a \"$PYYAML_ROOT/yaml\" " &
        "\"$PYYAML_ROOT/_yaml\" \"$PYYAML_ROOT/PyYAML.egg-info\" $out/" &
        YamllintRoot & "/"
      shell "PATHSPEC_ROOT=$(python-pathspec) && cp -a \"$PATHSPEC_ROOT/pathspec\" " &
        "\"$PATHSPEC_ROOT/pathspec.egg-info\" $out/" & YamllintRoot & "/"
      shell YamllintLauncherCommand
      shell "chmod +x $out/bin/yamllint"
      shell YamllintByteCompile
      shell YamllintSelfCheck

  runtimeDeps:
    "python3 >=3.10"
