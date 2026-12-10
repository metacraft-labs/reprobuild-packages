## The `tmuxp` recipe: the PyPI sdist, assembled with the catalog's libtmux
## and PyYAML module trees into one prefix behind a launcher.

import std/[sequtils, strutils, unittest]

import repro_project_dsl
import ./repro

proc buildCommands(): seq[string] =
  resetDslPortShellStateForPackage("tmuxpSource")
  buildTmuxpSourcePackage()
  registeredShellActions("tmuxpSource").mapIt(it.command)

suite "tmuxp source recipe":
  test "pins the PyPI sdist":
    let spec = registeredFetchSpec("tmuxpSource")
    check spec.url == "https://files.pythonhosted.org/packages/fd/ab/f1738d5e2cb4731692071b77403375b8c692bb050c3b69bfdc103b86669f/tmuxp-1.84.0.tar.gz"
    check spec.hashHex ==
      "eae5eb933e109d829f9f07a6eba10dba3a17e6387da3fe5dce329b5a5b021e83"
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1
    let versions = registeredVersions("tmuxpSource")
    check versions.len == 1
    check versions[0].version == TmuxpVersion
    check spec.url.endsWith("/tmuxp-" & TmuxpVersion & ".tar.gz")

  test "publishes the tmuxp command":
    let artifacts = registeredArtifacts("tmuxpSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "tmuxp"
    check artifacts[0].kind == dakExecutable

  test "takes its two dependencies from their catalog recipes":
    # pyproject.toml: `libtmux~=0.70.0` and `PyYAML>=6.0`, nothing else.
    check registeredAuthoredNativeBuildDeps("tmuxpSource") ==
      @TmuxpNativeBuildDeps
    let commands = buildCommands()
    check commands.anyIt("for dep in python-libtmux python-pyyaml;" in it and
      "root=$($dep)" in it)
    check commands.anyIt(it == "cp -a $extracted/src/tmuxp $out/" &
      TmuxpSitePackages & "/")
    # The C compiler never runs: every module is pure Python.
    for dep in registeredNativeBuildDeps("tmuxpSource"):
      check not dep.startsWith("gcc")
      check not dep.startsWith("clang")

  test "imports the assembled CLI at build time":
    let commands = buildCommands()
    let checks = commands.filterIt("import tmuxp.cli, libtmux, yaml" in it)
    check checks.len == 1
    check ("PYTHONPATH=$out/" & TmuxpSitePackages) in checks[0]
    check "PYTHONDONTWRITEBYTECODE=1" in checks[0]

  test "the launcher keeps the working directory off the module path":
    check '\'' notin TmuxpLauncher
    check TmuxpLauncher.startsWith("#!/bin/sh\n")
    check "exec python3 -P -c" in TmuxpLauncher
    check "from tmuxp.cli import cli" in TmuxpLauncher
    check ("/" & TmuxpSitePackages) in TmuxpLauncher
    check "readlink -f" in TmuxpLauncher
    check buildCommands().anyIt("> $out/bin/tmuxp" in it)

  test "needs python3 and tmux at run time":
    check registeredRuntimeDeps("tmuxpSource") == @TmuxpRuntimeDeps
