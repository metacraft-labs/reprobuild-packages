## Contract tests for the pycodestyle source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc buildCommands(): seq[string] =
  resetDslPortShellStateForPackage("pythonPycodestyleSource")
  buildPythonPycodestyleSourcePackage()
  registeredShellActions("pythonPycodestyleSource").mapIt(it.command)

suite "pythonPycodestyleSource source recipe":
  test "pins the PyPI sdist":
    let spec = registeredFetchSpec("pythonPycodestyleSource")
    check spec.url == PycodestyleSourceUrl
    check spec.url.startsWith("https://files.pythonhosted.org/packages/")
    check spec.url.endsWith("/pycodestyle-" & PycodestyleVersion & ".tar.gz")
    check spec.hashHex == PycodestyleSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("pythonPycodestyleSource")
    check versions.len == 1
    check versions[0].version == PycodestyleVersion
    check versions[0].sourceRevision == PycodestyleVersion
    check versions[0].sourceUrl == PycodestyleSourceUrl
    check versions[0].sourceRepository == PycodestyleSourceRepository

  test "declares the tools its copy steps run and nothing else":
    check registeredAuthoredNativeBuildDeps("pythonPycodestyleSource") ==
      @PycodestyleNativeBuildDeps
    check registeredBuildDeps("pythonPycodestyleSource").len == 0
    check registeredRuntimeDeps("pythonPycodestyleSource").len == 0

  test "installs the module together with its distribution metadata":
    # flake8 calls importlib.metadata.distribution("pycodestyle") to label
    # its E and W checkers.
    let commands = buildCommands()
    let copies = commands.filterIt(it.startsWith("cp -a "))
    check copies.len == 1
    check copies[0] == "cp -a $extracted/pycodestyle.py " &
      "$extracted/pycodestyle.egg-info $out/" & PycodestyleModuleRoot & "/"
    for entry in PycodestyleInstalledEntries:
      check ("$extracted/" & entry & " ") in copies[0]
    check commands[0].startsWith("rm -rf $out/" & PycodestyleModuleRoot & " ")
    check commands.allIt("setup.py" notin it)

  test "publishes the module-root command":
    let commands = buildCommands()
    check commands.anyIt(it.startsWith("printf '#!/bin/sh\n") and
      "/../share/python-modules" in it and
      it.endsWith("> $out/bin/python-pycodestyle"))
    check commands[^1] == "chmod +x $out/bin/python-pycodestyle"
    let artifacts = registeredArtifacts("pythonPycodestyleSource")
    check artifacts.mapIt(it.artifactName) == @["python-pycodestyle"]
    check artifacts[0].kind == dakExecutable
