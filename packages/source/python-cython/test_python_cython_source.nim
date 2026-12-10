## Interface and build-step tests for the Cython source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

suite "pythonCythonSource source recipe":
  test "pins the PyPI sdist":
    let spec = registeredFetchSpec("pythonCythonSource")
    check spec.url == CythonSourceUrl
    check spec.url.startsWith("https://files.pythonhosted.org/packages/")
    check spec.url.endsWith("/cython-" & CythonVersion & ".tar.gz")
    check spec.hashHex == CythonSourceHash
    check spec.kind == dfkTarball
    check spec.extractStrip == 1
    let versions = registeredVersions("pythonCythonSource")
    check versions.len == 1
    check versions[0].version == CythonVersion

  test "copies the pure Python compiler without building it":
    check registeredAuthoredNativeBuildDeps("pythonCythonSource").len == 0
    resetDslPortShellStateForPackage("pythonCythonSource")
    buildPythonCythonSourcePackage()
    let commands = registeredShellActions("pythonCythonSource").mapIt(it.command)
    check commands.anyIt("$extracted/Cython" in it and
      "$extracted/pyximport" in it and "$extracted/cython.py" in it)
    check commands.allIt("setup.py" notin it)

  test "publishes the module-root command":
    let artifacts = registeredArtifacts("pythonCythonSource")
    check artifacts.mapIt(it.artifactName) == @["python-cython"]
