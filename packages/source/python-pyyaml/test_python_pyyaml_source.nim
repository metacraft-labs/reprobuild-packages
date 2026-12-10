## The `python-pyyaml` recipe: the PyPI sdist's pure-Python packages,
## copied as a module tree without pip.

import std/[sequtils, strutils, unittest]

import repro_project_dsl
import ./repro

proc buildCommands(): seq[string] =
  resetDslPortShellStateForPackage("pythonPyyamlSource")
  buildPythonPyyamlSourcePackage()
  registeredShellActions("pythonPyyamlSource").mapIt(it.command)

suite "python-pyyaml source recipe":
  test "pins the PyPI sdist":
    let spec = registeredFetchSpec("pythonPyyamlSource")
    check spec.url == "https://files.pythonhosted.org/packages/76/b8/c0b780928e2fb1c87e9e375818c6f121da2398b071012d1747be300b83f4/pyyaml-6.0.4.tar.gz"
    check spec.hashHex ==
      "e24bf71af8a432d7808fabff134d38dfe16d3cbb41f2873bb4b1e42422de0a1a"
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1
    let versions = registeredVersions("pythonPyyamlSource")
    check versions.len == 1
    check versions[0].version == PyyamlVersion
    check spec.url.endsWith("/pyyaml-" & PyyamlVersion & ".tar.gz")

  test "publishes the module-root command":
    let artifacts = registeredArtifacts("pythonPyyamlSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "python-pyyaml"
    check artifacts[0].kind == dakExecutable

  test "copies both packages setup.py installs":
    let commands = buildCommands()
    check commands.anyIt(it == "cp -a $extracted/lib/yaml $extracted/lib/_yaml $out/" &
      PyyamlModuleRoot & "/")
    check commands.anyIt("> $out/bin/python-pyyaml" in it)

  test "realizes the pure-Python configuration: no compiler, no libyaml":
    check registeredAuthoredNativeBuildDeps("pythonPyyamlSource") ==
      @PyyamlNativeBuildDeps
    for dep in registeredNativeBuildDeps("pythonPyyamlSource"):
      check not dep.startsWith("gcc")
      check not dep.startsWith("clang")
      check not dep.startsWith("python-cython")
      check not dep.startsWith("libyaml")
    check registeredBuildDeps("pythonPyyamlSource").len == 0
