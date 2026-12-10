## The `python-dateutil` recipe: the PyPI sdist of 4.0.0, copied as a module
## tree without pip and published through a command that prints the tree's
## root.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

const
  ExpectedUrl =
    "https://files.pythonhosted.org/packages/18/39/b3927f3616f6223832f9b760e4208e8a7c7e1dea2b4d9ad7d32a5d214c3a/python_dateutil-4.0.0.tar.gz"
  ExpectedHash =
    "d7295ff14fdc0f92f662100bfb6c551d160ca090f2939f1ec5b9794265c03f06"

suite "python-dateutil source recipe":
  test "pins the PyPI sdist by the digest PyPI publishes":
    let spec = registeredFetchSpec("pythonDateutilSource")
    check spec.url == ExpectedUrl
    check spec.hashHex == ExpectedHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1
    let versions = registeredVersions("pythonDateutilSource")
    check versions.len == 1
    check versions[0].version == "4.0.0"
    check versions[0].sourceRevision == "4.0.0"
    check versions[0].sourceUrl == ExpectedUrl
    check versions[0].sourceRepository == "https://github.com/dateutil/dateutil"

  test "publishes the module-root command":
    let artifacts = registeredArtifacts("pythonDateutilSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "python-dateutil"
    check artifacts[0].kind == dakExecutable

  test "declares its shell helpers and no toolchain":
    # Pure Python copied into place: a compiler or an interpreter here would
    # mean the module had grown an extension and stopped being this recipe.
    const helpers = ["sh", "mkdir", "cp", "chmod"]
    let nativeDeps = registeredNativeBuildDeps("pythonDateutilSource")
    for tool in helpers:
      check tool in nativeDeps
    for dep in registeredAuthoredNativeBuildDeps("pythonDateutilSource"):
      check dep in helpers
    for dep in nativeDeps:
      check not dep.startsWith("gcc")
      check not dep.startsWith("clang")
      check not dep.startsWith("python3")

  test "requires the catalog modules it imports":
    check registeredRuntimeDeps("pythonDateutilSource") == @["python-tzdata"]

  test "copies the module tree and writes the root command":
    let rows = registeredShellActions("pythonDateutilSource")
    check rows.len == 4
    check rows[0].command == "mkdir -p $out/bin $out/share/python-modules"
    check rows[1].command ==
      "cp -a $extracted/src/dateutil $out/share/python-modules/"
    check rows[2].command.startsWith("printf '#!/bin/sh")
    check "../share/python-modules" in rows[2].command
    check rows[2].command.endsWith("> $out/bin/python-dateutil")
    check rows[3].command == "chmod +x $out/bin/python-dateutil"
