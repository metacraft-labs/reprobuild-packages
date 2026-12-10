## Contract tests for the pyflakes source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc buildCommands(): seq[string] =
  resetDslPortShellStateForPackage("pythonPyflakesSource")
  buildPythonPyflakesSourcePackage()
  registeredShellActions("pythonPyflakesSource").mapIt(it.command)

suite "pythonPyflakesSource source recipe":
  test "pins the PyPI sdist":
    let spec = registeredFetchSpec("pythonPyflakesSource")
    check spec.url == PyflakesSourceUrl
    check spec.url.startsWith("https://files.pythonhosted.org/packages/")
    check spec.url.endsWith("/pyflakes-" & PyflakesVersion & ".tar.gz")
    check spec.hashHex == PyflakesSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("pythonPyflakesSource")
    check versions.len == 1
    check versions[0].version == PyflakesVersion
    check versions[0].sourceRevision == PyflakesVersion
    check versions[0].sourceUrl == PyflakesSourceUrl
    check versions[0].sourceRepository == PyflakesSourceRepository

  test "declares the tools its copy steps run and nothing else":
    check registeredAuthoredNativeBuildDeps("pythonPyflakesSource") ==
      @PyflakesNativeBuildDeps
    check registeredBuildDeps("pythonPyflakesSource").len == 0
    check registeredRuntimeDeps("pythonPyflakesSource").len == 0

  test "installs the package together with its distribution metadata":
    # flake8 calls importlib.metadata.distribution("pyflakes"); a copy of
    # the package alone makes it fail to start.
    let commands = buildCommands()
    let copies = commands.filterIt(it.startsWith("cp -a "))
    check copies.len == 1
    check copies[0] == "cp -a $extracted/pyflakes $extracted/pyflakes.egg-info $out/" &
      PyflakesModuleRoot & "/"
    for entry in PyflakesInstalledEntries:
      check ("$extracted/" & entry & " ") in copies[0]
    check commands[0].startsWith("rm -rf $out/" & PyflakesModuleRoot & " ")
    check commands.allIt("setup.py" notin it)

  test "publishes the module-root command":
    let commands = buildCommands()
    check commands.anyIt(it.startsWith("printf '#!/bin/sh\n") and
      "/../share/python-modules" in it and
      it.endsWith("> $out/bin/python-pyflakes"))
    check commands[^1] == "chmod +x $out/bin/python-pyflakes"
    let artifacts = registeredArtifacts("pythonPyflakesSource")
    check artifacts.mapIt(it.artifactName) == @["python-pyflakes"]
    check artifacts[0].kind == dakExecutable
