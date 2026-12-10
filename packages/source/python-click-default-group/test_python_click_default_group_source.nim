## Interface and build-step tests for the click-default-group source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

suite "pythonClickDefaultGroupSource source recipe":
  test "pins the PyPI sdist":
    let spec = registeredFetchSpec("pythonClickDefaultGroupSource")
    check spec.url == ClickDefaultGroupSourceUrl
    check spec.url.startsWith("https://files.pythonhosted.org/packages/")
    check spec.url.endsWith(
      "/click_default_group-" & ClickDefaultGroupVersion & ".tar.gz")
    check spec.hashHex == ClickDefaultGroupSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1
    let versions = registeredVersions("pythonClickDefaultGroupSource")
    check versions.len == 1
    check versions[0].version == ClickDefaultGroupVersion
    check versions[0].sourceRevision == "v" & ClickDefaultGroupVersion
    check versions[0].sourceRepository == ClickDefaultGroupSourceRepository

  test "copies the single module and its metadata without building it":
    check registeredAuthoredNativeBuildDeps("pythonClickDefaultGroupSource").len == 0
    resetDslPortShellStateForPackage("pythonClickDefaultGroupSource")
    buildPythonClickDefaultGroupSourcePackage()
    let commands =
      registeredShellActions("pythonClickDefaultGroupSource").mapIt(it.command)
    check commands.anyIt(it == "cp -a $extracted/click_default_group.py " &
      "$out/share/python-modules/")
    check commands.anyIt(it == "cp $extracted/PKG-INFO $out/share/python-modules/" &
      "click_default_group-1.2.4.dist-info/METADATA")
    check commands.allIt("flit" notin it and "setup.py" notin it)

  test "needs Click at run time":
    check registeredRuntimeDeps("pythonClickDefaultGroupSource") ==
      @["python-click"]

  test "publishes the module-root command":
    let artifacts = registeredArtifacts("pythonClickDefaultGroupSource")
    check artifacts.mapIt(it.artifactName) == @["python-click-default-group"]
    check artifacts[0].kind == dakExecutable
