## Interface and build-step tests for the python-dateutil source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

suite "pythonDateutilSource source recipe":
  test "pins the PyPI sdist":
    let spec = registeredFetchSpec("pythonDateutilSource")
    check spec.url == DateutilSourceUrl
    check spec.url.startsWith("https://files.pythonhosted.org/packages/")
    check spec.url.endsWith("/python-dateutil-" & DateutilVersion & ".tar.gz")
    check spec.hashHex == DateutilSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1
    let versions = registeredVersions("pythonDateutilSource")
    check versions.len == 1
    check versions[0].version == DateutilVersion
    check versions[0].sourceRepository == DateutilSourceRepository

  test "copies the package with its zone database and metadata, unbuilt":
    check registeredAuthoredNativeBuildDeps("pythonDateutilSource").len == 0
    resetDslPortShellStateForPackage("pythonDateutilSource")
    buildPythonDateutilSourcePackage()
    let commands = registeredShellActions("pythonDateutilSource").mapIt(it.command)
    # The whole package directory: `_version.py` and the bundled
    # `zoneinfo/dateutil-zoneinfo.tar.gz` come with it.
    check commands.anyIt(
      it == "cp -a $extracted/src/dateutil $out/share/python-modules/")
    check commands.anyIt(it == "cp $extracted/PKG-INFO $out/share/python-modules/" &
      "python_dateutil-2.9.0.post0.dist-info/METADATA")
    check commands.allIt("setup.py" notin it)

  test "needs six at run time":
    check registeredRuntimeDeps("pythonDateutilSource") == @["python-six"]

  test "publishes the module-root command":
    let artifacts = registeredArtifacts("pythonDateutilSource")
    check artifacts.mapIt(it.artifactName) == @["python-dateutil"]
    check artifacts[0].kind == dakExecutable
