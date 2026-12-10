## Interface and build-step tests for the Click source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

suite "pythonClickSource source recipe":
  test "pins the PyPI sdist":
    let spec = registeredFetchSpec("pythonClickSource")
    check spec.url == ClickSourceUrl
    check spec.url.startsWith("https://files.pythonhosted.org/packages/")
    check spec.url.endsWith("/click-" & ClickVersion & ".tar.gz")
    check spec.hashHex == ClickSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1
    let versions = registeredVersions("pythonClickSource")
    check versions.len == 1
    check versions[0].version == ClickVersion
    check versions[0].sourceRevision == ClickVersion
    check versions[0].sourceRepository == ClickSourceRepository

  test "copies the pure Python package and its metadata without building it":
    check registeredAuthoredNativeBuildDeps("pythonClickSource").len == 0
    resetDslPortShellStateForPackage("pythonClickSource")
    buildPythonClickSourcePackage()
    let commands = registeredShellActions("pythonClickSource").mapIt(it.command)
    check commands.anyIt(
      it == "cp -a $extracted/src/click $out/share/python-modules/")
    check commands.anyIt(it == "cp $extracted/PKG-INFO " &
      "$out/share/python-modules/click-8.5.1.dist-info/METADATA")
    check commands.allIt("flit" notin it and "setup.py" notin it)

  test "needs nothing outside the standard library at run time":
    check registeredRuntimeDeps("pythonClickSource").len == 0

  test "publishes the module-root command":
    let artifacts = registeredArtifacts("pythonClickSource")
    check artifacts.mapIt(it.artifactName) == @["python-click"]
    check artifacts[0].kind == dakExecutable
