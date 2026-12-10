## The `python-watchdog` recipe: the PyPI sdist of 7.1.1, copied as a module
## tree without pip and published through a command that prints the tree's
## root.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

const
  ExpectedUrl =
    "https://files.pythonhosted.org/packages/33/d3/38e18c9559b96fca53df98979e72cafcd498aba41b57f0830fc31008ffc2/watchdog-7.1.1.tar.gz"
  ExpectedHash =
    "d7dc3bf0c3417c002ee976e958479c54d8ca18cbb3532fadbe69511fa389da15"

suite "python-watchdog source recipe":
  test "pins the PyPI sdist by the digest PyPI publishes":
    let spec = registeredFetchSpec("pythonWatchdogSource")
    check spec.url == ExpectedUrl
    check spec.hashHex == ExpectedHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1
    let versions = registeredVersions("pythonWatchdogSource")
    check versions.len == 1
    check versions[0].version == "7.1.1"
    check versions[0].sourceRevision == "7.1.1"
    check versions[0].sourceUrl == ExpectedUrl
    check versions[0].sourceRepository == "https://github.com/gorakhargosh/watchdog"

  test "publishes the module-root command":
    let artifacts = registeredArtifacts("pythonWatchdogSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "python-watchdog"
    check artifacts[0].kind == dakExecutable

  test "declares its shell helpers and no toolchain":
    # Pure Python copied into place: a compiler or an interpreter here would
    # mean the module had grown an extension and stopped being this recipe.
    const helpers = ["sh", "mkdir", "cp", "chmod"]
    let nativeDeps = registeredNativeBuildDeps("pythonWatchdogSource")
    for tool in helpers:
      check tool in nativeDeps
    for dep in registeredAuthoredNativeBuildDeps("pythonWatchdogSource"):
      check dep in helpers
    for dep in nativeDeps:
      check not dep.startsWith("gcc")
      check not dep.startsWith("clang")
      check not dep.startsWith("python3")

  test "requires the catalog modules it imports":
    check registeredRuntimeDeps("pythonWatchdogSource") == newSeq[string]()

  test "copies the module tree and writes the root command":
    let rows = registeredShellActions("pythonWatchdogSource")
    check rows.len == 4
    check rows[0].command == "mkdir -p $out/bin $out/share/python-modules"
    check rows[1].command ==
      "cp -a $extracted/src/watchdog $out/share/python-modules/"
    check rows[2].command.startsWith("printf '#!/bin/sh")
    check "../share/python-modules" in rows[2].command
    check rows[2].command.endsWith("> $out/bin/python-watchdog")
    check rows[3].command == "chmod +x $out/bin/python-watchdog"
