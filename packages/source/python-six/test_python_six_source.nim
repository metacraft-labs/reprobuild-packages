## Interface and build-step tests for the six source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

suite "pythonSixSource source recipe":
  test "pins the PyPI sdist":
    let spec = registeredFetchSpec("pythonSixSource")
    check spec.url == SixSourceUrl
    check spec.url.startsWith("https://files.pythonhosted.org/packages/")
    check spec.url.endsWith("/six-" & SixVersion & ".tar.gz")
    check spec.hashHex == SixSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1
    let versions = registeredVersions("pythonSixSource")
    check versions.len == 1
    check versions[0].version == SixVersion
    check versions[0].sourceRepository == SixSourceRepository

  test "copies the single module and its metadata without building it":
    check registeredAuthoredNativeBuildDeps("pythonSixSource").len == 0
    resetDslPortShellStateForPackage("pythonSixSource")
    buildPythonSixSourcePackage()
    let commands = registeredShellActions("pythonSixSource").mapIt(it.command)
    check commands.anyIt(it == "cp -a $extracted/six.py $out/share/python-modules/")
    check commands.anyIt(it == "cp $extracted/PKG-INFO " &
      "$out/share/python-modules/six-1.17.0.dist-info/METADATA")
    check commands.allIt("setup.py" notin it)

  test "needs nothing outside the standard library at run time":
    check registeredRuntimeDeps("pythonSixSource").len == 0

  test "publishes the module-root command":
    let artifacts = registeredArtifacts("pythonSixSource")
    check artifacts.mapIt(it.artifactName) == @["python-six"]
    check artifacts[0].kind == dakExecutable
