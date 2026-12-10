## Interface and build-step tests for the wcwidth source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc buildCommands(): seq[string] =
  resetDslPortShellStateForPackage("pythonWcwidthSource")
  buildPythonWcwidthSourcePackage()
  registeredShellActions("pythonWcwidthSource").mapIt(it.command)

suite "pythonWcwidthSource source recipe":
  test "pins the PyPI sdist":
    let spec = registeredFetchSpec("pythonWcwidthSource")
    check spec.url == WcwidthSourceUrl
    check spec.url.startsWith("https://files.pythonhosted.org/packages/")
    check spec.url.endsWith("/wcwidth-" & WcwidthVersion & ".tar.gz")
    check spec.hashHex == WcwidthSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("pythonWcwidthSource")
    check versions.len == 1
    check versions[0].version == WcwidthVersion
    check versions[0].sourceRevision == WcwidthVersion
    check versions[0].sourceUrl == WcwidthSourceUrl
    check versions[0].sourceRepository == WcwidthSourceRepository

  test "declares the tools of its copy steps and no dependencies":
    check registeredAuthoredNativeBuildDeps("pythonWcwidthSource") ==
      @WcwidthNativeBuildDeps
    check registeredBuildDeps("pythonWcwidthSource").len == 0
    check registeredRuntimeDeps("pythonWcwidthSource").len == 0

  test "copies the whole package and leaves out the C accelerator":
    let commands = buildCommands()
    check commands.anyIt(it == "cp -a $extracted/wcwidth $out/" &
      WcwidthModuleRoot & "/")
    check commands.anyIt(it == "rm -f $out/" & WcwidthModuleRoot &
      "/wcwidth/_wcwidth_c.c")
    # Pure Python: nothing is compiled or installed through a frontend.
    check commands.allIt("setup.py" notin it and "pip" notin it and
      "build_ext" notin it)

  test "publishes the module-root command":
    let commands = buildCommands()
    check commands.anyIt("> $out/bin/python-wcwidth" in it and
      "../share/python-modules" in it)
    check commands.anyIt(it == "chmod +x $out/bin/python-wcwidth")
    let artifacts = registeredArtifacts("pythonWcwidthSource")
    check artifacts.mapIt(it.artifactName) == @["python-wcwidth"]
    check artifacts[0].kind == dakExecutable
