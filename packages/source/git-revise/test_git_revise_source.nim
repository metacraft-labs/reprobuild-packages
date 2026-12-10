## Interface and build-step tests for the git-revise source recipe.
##
## The recipe installs a pure-Python package without a build backend (see
## its header), so these tests pin what replaces one: the copy of the
## package, the launcher pip would otherwise write, and the version check
## that proves the copy imports.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc buildCommands(): seq[string] =
  resetDslPortShellStateForPackage("gitReviseSource")
  buildGitReviseSourcePackage()
  registeredShellActions("gitReviseSource").mapIt(it.command)

suite "gitReviseSource source recipe":
  test "pins the PyPI sdist by the digest PyPI publishes":
    let spec = registeredFetchSpec("gitReviseSource")
    check spec.url == GitReviseSourceUrl
    check spec.url.startsWith("https://files.pythonhosted.org/packages/")
    check spec.url.endsWith("/git_revise-" & GitReviseVersion & ".tar.gz")
    check spec.hashHex ==
      "3239b1809cd659b33f6f323d3bfca5c7e3a9eb2eace223cf63b346f91c8c831c"
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    # The sdist wraps its tree in `git_revise-0.8.0/`.
    check spec.extractStrip == 1

    let versions = registeredVersions("gitReviseSource")
    check versions.len == 1
    check versions[0].version == GitReviseVersion
    check versions[0].sourceRevision == "v" & GitReviseVersion
    check versions[0].sourceRepository == GitReviseSourceRepository

  test "declares the interpreter and git, and no packaging frontend":
    check registeredAuthoredNativeBuildDeps("gitReviseSource") ==
      @GitReviseNativeBuildDeps
    check registeredRuntimeDeps("gitReviseSource") == @GitReviseRuntimeDeps
    # Nothing in the build imports setuptools, hatchling or pip; declaring
    # them would add an install the build never uses.
    for dep in registeredAuthoredNativeBuildDeps("gitReviseSource"):
      check not dep.startsWith("python-")
      check not dep.startsWith("pip")

  test "copies the package and writes an isolated launcher":
    let commands = buildCommands()
    check commands.anyIt("cp -a $extracted/gitrevise $out/" &
      GitReviseModuleRoot & "/" in it)
    let launcher = commands.filterIt("> $out/bin/git-revise" in it)
    check launcher.len == 1
    check "#!/usr/bin/env python3" in launcher[0]
    # The package root comes first on sys.path and is found from the
    # launcher's real path, not from the current directory.
    check "sys.path.insert(0," in launcher[0]
    check "os.path.realpath(__file__)" in launcher[0]
    check "from gitrevise.tui import main" in launcher[0]
    # Each line is passed single-quoted to printf.
    for line in GitReviseLauncherLines:
      check '\'' notin line
    check commands.allIt("setup.py" notin it and "pip " notin it)
    check commands.anyIt(it == "chmod +x $out/bin/git-revise")

  test "the build checks the installed command reports the pinned version":
    let commands = buildCommands()
    let versionCheck = commands.filterIt("--version" in it)
    check versionCheck.len == 1
    check "python3 $out/bin/git-revise --version" in versionCheck[0]
    check "= " & GitReviseVersion in versionCheck[0]

  test "publishes the git-revise command":
    let artifacts = registeredArtifacts("gitReviseSource")
    check artifacts.mapIt(it.artifactName) == @["git-revise"]
    check artifacts[0].kind == dakExecutable
