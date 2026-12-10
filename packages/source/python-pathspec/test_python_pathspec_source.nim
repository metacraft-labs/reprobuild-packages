## Contract tests for the pathspec source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc buildCommands(): seq[string] =
  resetDslPortShellStateForPackage("pythonPathspecSource")
  buildPythonPathspecSourcePackage()
  registeredShellActions("pythonPathspecSource").mapIt(it.command)

suite "pythonPathspecSource source recipe":
  test "pins the PyPI sdist":
    let spec = registeredFetchSpec("pythonPathspecSource")
    check spec.url == PathspecSourceUrl
    check spec.url.startsWith("https://files.pythonhosted.org/packages/")
    check spec.url.endsWith("/pathspec-" & PathspecVersion & ".tar.gz")
    check spec.hashHex == PathspecSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("pythonPathspecSource")
    check versions.len == 1
    check versions[0].version == PathspecVersion
    check versions[0].sourceRevision == PathspecVersion
    check versions[0].sourceUrl == PathspecSourceUrl
    check versions[0].sourceRepository == PathspecSourceRepository

  test "declares the tools its copy steps run and nothing else":
    check registeredAuthoredNativeBuildDeps("pythonPathspecSource") ==
      @PathspecNativeBuildDeps
    check registeredBuildDeps("pythonPathspecSource").len == 0
    check registeredRuntimeDeps("pythonPathspecSource").len == 0

  test "installs the package and the sdist's core metadata":
    # A flit sdist has no .egg-info; its PKG-INFO is the core metadata,
    # installed where importlib.metadata finds a `pathspec` distribution.
    let commands = buildCommands()
    check commands[0].startsWith("rm -rf $out/" & PathspecModuleRoot & " ")
    check commands[0].endsWith("$out/" & PathspecModuleRoot & "/pathspec.egg-info")
    check "cp -a $extracted/pathspec $out/" & PathspecModuleRoot & "/" in commands
    check "cp $extracted/PKG-INFO $out/" & PathspecModuleRoot &
      "/pathspec.egg-info/PKG-INFO" in commands
    for entry in PathspecInstalledEntries:
      check commands.anyIt(("$out/" & PathspecModuleRoot & "/" & entry) in it or
        (("$extracted/" & entry & " ") in it))
    check commands.allIt("setup.py" notin it and "flit" notin it)

  test "publishes the module-root command":
    let commands = buildCommands()
    check commands.anyIt(it.startsWith("printf '#!/bin/sh\n") and
      "/../share/python-modules" in it and
      it.endsWith("> $out/bin/python-pathspec"))
    check commands[^1] == "chmod +x $out/bin/python-pathspec"
    let artifacts = registeredArtifacts("pythonPathspecSource")
    check artifacts.mapIt(it.artifactName) == @["python-pathspec"]
    check artifacts[0].kind == dakExecutable
