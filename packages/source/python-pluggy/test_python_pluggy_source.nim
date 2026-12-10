## Interface and build-step tests for the pluggy source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

suite "pythonPluggySource source recipe":
  test "pins the PyPI sdist":
    let spec = registeredFetchSpec("pythonPluggySource")
    check spec.url == PluggySourceUrl
    check spec.url.startsWith("https://files.pythonhosted.org/packages/")
    check spec.url.endsWith("/pluggy-" & PluggyVersion & ".tar.gz")
    check spec.hashHex == PluggySourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1
    let versions = registeredVersions("pythonPluggySource")
    check versions.len == 1
    check versions[0].version == PluggyVersion
    check versions[0].sourceRepository == PluggySourceRepository

  test "copies the package and the metadata its version comes from, unbuilt":
    check registeredAuthoredNativeBuildDeps("pythonPluggySource").len == 0
    resetDslPortShellStateForPackage("pythonPluggySource")
    buildPythonPluggySourcePackage()
    let commands = registeredShellActions("pythonPluggySource").mapIt(it.command)
    check commands.anyIt(
      it == "cp -a $extracted/src/pluggy $out/share/python-modules/")
    # `pluggy.__version__` is `importlib.metadata.version("pluggy")`.
    check commands.anyIt(it == "cp $extracted/PKG-INFO " &
      "$out/share/python-modules/pluggy-1.7.0.dist-info/METADATA")
    check commands.allIt("setup.py" notin it)

  test "needs nothing outside the standard library at run time":
    check registeredRuntimeDeps("pythonPluggySource").len == 0

  test "publishes the module-root command":
    let artifacts = registeredArtifacts("pythonPluggySource")
    check artifacts.mapIt(it.artifactName) == @["python-pluggy"]
    check artifacts[0].kind == dakExecutable
