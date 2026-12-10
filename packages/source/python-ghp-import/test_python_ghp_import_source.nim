## The `python-ghp-import` recipe: the PyPI sdist of 2.1.0, copied as a module
## tree without pip and published through a command that prints the tree's
## root.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

const
  ExpectedUrl =
    "https://files.pythonhosted.org/packages/d9/29/d40217cbe2f6b1359e00c6c307bb3fc876ba74068cbab3dde77f03ca0dc4/ghp-import-2.1.0.tar.gz"
  ExpectedHash =
    "9c535c4c61193c2df8871222567d7fd7e5014d835f97dc7b7439069e2413d343"

suite "python-ghp-import source recipe":
  test "pins the PyPI sdist by the digest PyPI publishes":
    let spec = registeredFetchSpec("pythonGhpImportSource")
    check spec.url == ExpectedUrl
    check spec.hashHex == ExpectedHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1
    let versions = registeredVersions("pythonGhpImportSource")
    check versions.len == 1
    check versions[0].version == "2.1.0"
    check versions[0].sourceRevision == "2.1.0"
    check versions[0].sourceUrl == ExpectedUrl
    check versions[0].sourceRepository == "https://github.com/c-w/ghp-import"

  test "publishes the module-root command":
    let artifacts = registeredArtifacts("pythonGhpImportSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "python-ghp-import"
    check artifacts[0].kind == dakExecutable

  test "declares its shell helpers and no toolchain":
    # Pure Python copied into place: a compiler or an interpreter here would
    # mean the module had grown an extension and stopped being this recipe.
    const helpers = ["sh", "mkdir", "cp", "chmod"]
    let nativeDeps = registeredNativeBuildDeps("pythonGhpImportSource")
    for tool in helpers:
      check tool in nativeDeps
    for dep in registeredAuthoredNativeBuildDeps("pythonGhpImportSource"):
      check dep in helpers
    for dep in nativeDeps:
      check not dep.startsWith("gcc")
      check not dep.startsWith("clang")
      check not dep.startsWith("python3")

  test "requires the catalog modules it imports":
    check registeredRuntimeDeps("pythonGhpImportSource") == @["python-dateutil"]

  test "copies the module tree and writes the root command":
    let rows = registeredShellActions("pythonGhpImportSource")
    check rows.len == 4
    check rows[0].command == "mkdir -p $out/bin $out/share/python-modules"
    check rows[1].command ==
      "cp -a $extracted/ghp_import.py $out/share/python-modules/"
    check rows[2].command.startsWith("printf '#!/bin/sh")
    check "../share/python-modules" in rows[2].command
    check rows[2].command.endsWith("> $out/bin/python-ghp-import")
    check rows[3].command == "chmod +x $out/bin/python-ghp-import"
