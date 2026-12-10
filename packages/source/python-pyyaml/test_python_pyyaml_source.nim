## Contract tests for the PyYAML source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc buildCommands(): seq[string] =
  resetDslPortShellStateForPackage("pythonPyyamlSource")
  buildPythonPyyamlSourcePackage()
  registeredShellActions("pythonPyyamlSource").mapIt(it.command)

suite "pythonPyyamlSource source recipe":
  test "pins the PyPI sdist":
    let spec = registeredFetchSpec("pythonPyyamlSource")
    check spec.url == PyyamlSourceUrl
    check spec.url.startsWith("https://files.pythonhosted.org/packages/")
    check spec.url.endsWith("/pyyaml-" & PyyamlVersion & ".tar.gz")
    check spec.hashHex == PyyamlSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("pythonPyyamlSource")
    check versions.len == 1
    check versions[0].version == PyyamlVersion
    check versions[0].sourceRevision == PyyamlVersion
    check versions[0].sourceUrl == PyyamlSourceUrl
    check versions[0].sourceRepository == PyyamlSourceRepository

  test "declares the tools its copy steps run and nothing else":
    # No compiler, Cython or libyaml: the optional binding is not built.
    check registeredAuthoredNativeBuildDeps("pythonPyyamlSource") ==
      @PyyamlNativeBuildDeps
    check registeredBuildDeps("pythonPyyamlSource").len == 0
    check registeredRuntimeDeps("pythonPyyamlSource").len == 0

  test "installs both of setup.py's packages and their metadata from lib/":
    let commands = buildCommands()
    let copies = commands.filterIt(it.startsWith("cp -a "))
    check copies.len == 1
    check copies[0] == "cp -a $extracted/lib/yaml $extracted/lib/_yaml " &
      "$extracted/lib/PyYAML.egg-info $out/" & PyyamlModuleRoot & "/"
    for entry in PyyamlInstalledEntries:
      check ("$extracted/lib/" & entry & " ") in copies[0]
    check commands[0].startsWith("rm -rf $out/" & PyyamlModuleRoot & " ")
    check commands.allIt("setup.py" notin it and "_yaml.pyx" notin it and
      "cython" notin it.toLowerAscii)

  test "publishes the module-root command":
    let commands = buildCommands()
    check commands.anyIt(it.startsWith("printf '#!/bin/sh\n") and
      "/../share/python-modules" in it and
      it.endsWith("> $out/bin/python-pyyaml"))
    check commands[^1] == "chmod +x $out/bin/python-pyyaml"
    let artifacts = registeredArtifacts("pythonPyyamlSource")
    check artifacts.mapIt(it.artifactName) == @["python-pyyaml"]
    check artifacts[0].kind == dakExecutable
