## Contract tests for the mccabe source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc buildCommands(): seq[string] =
  resetDslPortShellStateForPackage("pythonMccabeSource")
  buildPythonMccabeSourcePackage()
  registeredShellActions("pythonMccabeSource").mapIt(it.command)

suite "pythonMccabeSource source recipe":
  test "pins the PyPI sdist":
    let spec = registeredFetchSpec("pythonMccabeSource")
    check spec.url == MccabeSourceUrl
    check spec.url.startsWith("https://files.pythonhosted.org/packages/")
    check spec.url.endsWith("/mccabe-" & MccabeVersion & ".tar.gz")
    check spec.hashHex == MccabeSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("pythonMccabeSource")
    check versions.len == 1
    check versions[0].version == MccabeVersion
    check versions[0].sourceRevision == MccabeVersion
    check versions[0].sourceUrl == MccabeSourceUrl
    check versions[0].sourceRepository == MccabeSourceRepository

  test "declares the tools its copy steps run and nothing else":
    check registeredAuthoredNativeBuildDeps("pythonMccabeSource") ==
      @MccabeNativeBuildDeps
    check registeredBuildDeps("pythonMccabeSource").len == 0
    check registeredRuntimeDeps("pythonMccabeSource").len == 0

  test "installs the module together with the metadata that registers it":
    # mccabe.egg-info/entry_points.txt is what puts C90 in flake8's
    # `flake8.extension` group.
    let commands = buildCommands()
    let copies = commands.filterIt(it.startsWith("cp -a "))
    check copies.len == 1
    check copies[0] == "cp -a $extracted/mccabe.py $extracted/mccabe.egg-info $out/" &
      MccabeModuleRoot & "/"
    for entry in MccabeInstalledEntries:
      check ("$extracted/" & entry & " ") in copies[0]
    check commands[0].startsWith("rm -rf $out/" & MccabeModuleRoot & " ")
    check commands.allIt("setup.py" notin it)

  test "publishes the module-root command":
    let commands = buildCommands()
    check commands.anyIt(it.startsWith("printf '#!/bin/sh\n") and
      "/../share/python-modules" in it and
      it.endsWith("> $out/bin/python-mccabe"))
    check commands[^1] == "chmod +x $out/bin/python-mccabe"
    let artifacts = registeredArtifacts("pythonMccabeSource")
    check artifacts.mapIt(it.artifactName) == @["python-mccabe"]
    check artifacts[0].kind == dakExecutable
