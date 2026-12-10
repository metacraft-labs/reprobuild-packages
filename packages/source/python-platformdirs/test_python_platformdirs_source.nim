## The `python-platformdirs` recipe: the PyPI sdist of 4.14.10, copied as a
## module tree without pip and published through a command that prints the
## tree's root.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

const
  ExpectedUrl =
    "https://files.pythonhosted.org/packages/d5/be/01f40680d6981259c43e296bcd52145da40fdeca1899878df8c744165430/platformdirs-4.14.10.tar.gz"
  ExpectedHash =
    "4c3da89ceb5c706064290a7c1e38bda618f8efeeecb10b738312a35ed6d9e2f0"

suite "python-platformdirs source recipe":
  test "pins the PyPI sdist by the digest PyPI publishes":
    let spec = registeredFetchSpec("pythonPlatformdirsSource")
    check spec.url == ExpectedUrl
    check spec.hashHex == ExpectedHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1
    let versions = registeredVersions("pythonPlatformdirsSource")
    check versions.len == 1
    check versions[0].version == "4.14.10"
    check versions[0].sourceRevision == "4.14.10"
    check versions[0].sourceUrl == ExpectedUrl
    check versions[0].sourceRepository == "https://github.com/tox-dev/platformdirs"

  test "publishes the module-root command":
    let artifacts = registeredArtifacts("pythonPlatformdirsSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "python-platformdirs"
    check artifacts[0].kind == dakExecutable

  test "declares its shell helpers and no toolchain":
    # Pure Python copied into place: a compiler or an interpreter here would
    # mean the module had grown an extension and stopped being this recipe.
    const helpers = ["sh", "mkdir", "cp", "chmod"]
    let nativeDeps = registeredNativeBuildDeps("pythonPlatformdirsSource")
    for tool in helpers:
      check tool in nativeDeps
    for dep in registeredAuthoredNativeBuildDeps("pythonPlatformdirsSource"):
      check dep in helpers
    for dep in nativeDeps:
      check not dep.startsWith("gcc")
      check not dep.startsWith("clang")
      check not dep.startsWith("python3")

  test "requires the catalog modules it imports":
    check registeredRuntimeDeps("pythonPlatformdirsSource") == newSeq[string]()

  test "copies the module tree and writes the root command":
    let rows = registeredShellActions("pythonPlatformdirsSource")
    check rows.len == 4
    check rows[0].command == "mkdir -p $out/bin $out/share/python-modules"
    check rows[1].command ==
      "cp -a $extracted/src/platformdirs $out/share/python-modules/"
    check rows[2].command.startsWith("printf '#!/bin/sh")
    check "../share/python-modules" in rows[2].command
    check rows[2].command.endsWith("> $out/bin/python-platformdirs")
    check rows[3].command == "chmod +x $out/bin/python-platformdirs"
