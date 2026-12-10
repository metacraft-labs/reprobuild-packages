## speedtest-cli from source: the command-line client that measures latency,
## download and upload bandwidth against Ookla's speedtest.net servers, built
## from upstream's PyPI source distribution with setuptools.
##
## ## What the version pins
##
## 2.1.3 (2021-04-08), upstream's latest release on PyPI and its newest tag
## (`v2.1.3`); nixpkgs packages the same release. The fetch pins
## `speedtest-cli-2.1.3.tar.gz` by the SHA-256 PyPI publishes for it; the
## file downloaded from PyPI matched it (2026-12-10), and so does the hash
## nixpkgs' `fetchPypi` records. Its `speedtest.py` and `setup.py` are
## byte-identical to the `v2.1.3` tag's. Built in the cloud sandbox (V2): a
## path-mode build, after which both commands answered `--version` and
## `--help`.
##
## ## How it is built
##
## Upstream's `setup.py` declares one module, `speedtest`, and two console
## entry points, `speedtest` and `speedtest-cli`, both `speedtest:main`; the
## module needs nothing beyond Python's standard library. nixpkgs builds it
## the same way (`buildPythonPackage` with `format = "setuptools"`, no
## dependencies, tests off because they need the network) and exposes no
## build options; Spack has no package for it.
##
## The build runs `setup.py build` with the catalog's setuptools and packaging
## module roots on PYTHONPATH (setuptools prefers an installed `packaging` to
## the copy it vendors). It runs on a copy of the source, so the fetched tree
## stays read-only whatever metadata setuptools writes beside `setup.py`.
## The built module lands in `share/speedtest-cli`, the way
## `packages/source/meson` keeps `mesonbuild` under `share/meson`.
##
## setuptools' own console scripts are not used: their `#!` line names the
## absolute path of the interpreter that ran the build. Instead each command
## is the same relocatable `sh` launcher, which finds `share/speedtest-cli`
## beside its own directory and calls `speedtest.main()` with the runtime
## `python3`. `-P` keeps the working directory off `sys.path`, as it is for a
## console script, so a `speedtest.py` there is never imported in place of
## this one; `sys.argv[0]` is the name the launcher was run as, so `--help`
## reads as it does upstream. `-P` needs Python 3.11.

import repro_project_dsl

const
  SpeedtestCliVersion* = "2.1.3"
  SpeedtestCliSourceUrl* =
    "https://files.pythonhosted.org/packages/85/d2/" &
    "32c8a30768b788d319f94cde3a77e0ccc1812dca464ad8062d3c4d703e06/" &
    "speedtest-cli-2.1.3.tar.gz"
  SpeedtestCliSourceHash* =
    "5e2773233cedb5fa3d8120eb7f97bcc4974b5221b254d33ff16e2f1d413d90f0"
  SpeedtestCliSourceRepository* = "https://github.com/sivel/speedtest-cli"
  SpeedtestCliModuleRoot* = "share/speedtest-cli"
    ## Where the built `speedtest.py` lives, relative to the prefix.
  SpeedtestCliCommands* = ["speedtest-cli", "speedtest"]
    ## Upstream's two console entry points, in declaration order.
  SpeedtestCliNativeBuildDeps* = [
    "python3 >=3.9",
    "python-setuptools",
    "python-packaging",
    "sh",
    "mkdir",
    "cp",
    "rm",
    "chmod",
  ]
  SpeedtestCliRuntimeDeps* = [
    "python3 >=3.11",
  ]
  SpeedtestCliLauncherLines* = [
    "#!/bin/sh",
    "BIN_DIR=${0%/*}",
    "[ \"$BIN_DIR\" = \"$0\" ] && BIN_DIR=.",
    "MODULE_ROOT=$(CDPATH= cd -- \"$BIN_DIR/../" & SpeedtestCliModuleRoot &
      "\" && pwd) || exit 1",
    "PYTHONPATH=\"$MODULE_ROOT${PYTHONPATH:+:$PYTHONPATH}\" exec python3 -P -c " &
      "\"import sys, speedtest; sys.argv[0] = sys.argv.pop(1); speedtest.main()\" " &
      "\"${0##*/}\" \"$@\"",
  ]
    ## The launcher, one line per element. `python3 -c CODE NAME ARGS...`
    ## sees `sys.argv == ["-c", NAME, ARGS...]`; the code moves NAME into
    ## `sys.argv[0]`, where argparse takes the program name from.

proc singleQuotedWords(words: openArray[string]): string =
  ## Each word as one single-quoted `sh` word, each preceded by a space.
  for word in words:
    doAssert '\'' notin word, "a launcher line cannot hold a single quote"
    result.add(" '" & word & "'")

const SpeedtestCliLauncherCommand* =
  "printf '%s\\n'" & singleQuotedWords(SpeedtestCliLauncherLines)
  ## Writes the launcher to its standard output.

package speedtestCliSource:
  versions:
    "2.1.3":
      sourceRevision = "v" & SpeedtestCliVersion
      sourceUrl = SpeedtestCliSourceUrl
      sourceRepository = SpeedtestCliSourceRepository

  fetch:
    url: SpeedtestCliSourceUrl
    sha256: SpeedtestCliSourceHash
    # The source distribution wraps its tree in `speedtest-cli-2.1.3/`.
    extractStrip: 1

  nativeBuildDeps:
    ## Runs `setup.py`; setuptools 80 needs Python 3.9.
    "python3 >=3.9"
    ## `setup.py` imports setuptools, and setuptools imports packaging. Both
    ## are pure-Python module roots, put on PYTHONPATH for that one step.
    "python-setuptools"
    "python-packaging"
    "sh"
    "mkdir"
    "cp"
    "rm"
    "chmod"

  executable `speedtest-cli`:
    build:
      shell "rm -rf $out/.speedtest-cli-build $out/" & SpeedtestCliModuleRoot &
        " && mkdir -p $out/.speedtest-cli-build $out/bin $out/" &
        SpeedtestCliModuleRoot
      shell "cp -a $extracted/. $out/.speedtest-cli-build/src/"
      shell "cd $out/.speedtest-cli-build/src && " &
        "PYTHONPATH=\"$(python-setuptools):$(python-packaging)\" " &
        "PYTHONNOUSERSITE=1 PYTHONDONTWRITEBYTECODE=1 " &
        "python3 setup.py --quiet build " &
        "--build-base $out/.speedtest-cli-build/build " &
        "--build-lib $out/" & SpeedtestCliModuleRoot
      shell "rm -rf $out/.speedtest-cli-build"
      shell "set -- $out/" & SpeedtestCliModuleRoot & "/*; " &
        "test \"$#\" -eq 1 && " &
        "test \"$1\" = \"$out/" & SpeedtestCliModuleRoot & "/speedtest.py\" || " &
        "{ echo 'expected setuptools to build exactly speedtest.py' >&2; exit 1; }"
      shell SpeedtestCliLauncherCommand & " > $out/bin/speedtest-cli"
      shell "cp $out/bin/speedtest-cli $out/bin/speedtest"
      shell "chmod 755 $out/bin/speedtest-cli $out/bin/speedtest"

  executable speedtest:
    ## Upstream's second entry point: a copy of the same launcher, which
    ## reports the name it was run as.
    discard

  runtimeDeps:
    ## The launcher runs `python3 -P`, which needs 3.11.
    "python3 >=3.11"
