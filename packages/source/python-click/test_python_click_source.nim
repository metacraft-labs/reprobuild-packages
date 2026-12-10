## The `python-click` recipe: the PyPI sdist of 8.5.1, copied as a module tree
## without pip and published through a command that prints the tree's root.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

const
  ExpectedUrl =
    "https://files.pythonhosted.org/packages/45/37/edbf1b0707709013c0cf2e8317e03d97ed29bf4cac709fe328904ae92a38/click-8.5.1.tar.gz"
  ExpectedHash =
    "9bbfada76703fd1d784b83eea012e3e8c6a001a876543ef104fa56aaaeb072b4"

suite "python-click source recipe":
  test "pins the PyPI sdist by the digest PyPI publishes":
    let spec = registeredFetchSpec("pythonClickSource")
    check spec.url == ExpectedUrl
    check spec.hashHex == ExpectedHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1
    let versions = registeredVersions("pythonClickSource")
    check versions.len == 1
    check versions[0].version == "8.5.1"
    check versions[0].sourceRevision == "8.5.1"
    check versions[0].sourceUrl == ExpectedUrl
    check versions[0].sourceRepository == "https://github.com/pallets/click"

  test "publishes the module-root command":
    let artifacts = registeredArtifacts("pythonClickSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "python-click"
    check artifacts[0].kind == dakExecutable

  test "declares its shell helpers and no toolchain":
    # Pure Python copied into place: a compiler or an interpreter here would
    # mean the module had grown an extension and stopped being this recipe.
    const helpers = ["sh", "mkdir", "cp", "chmod"]
    let nativeDeps = registeredNativeBuildDeps("pythonClickSource")
    for tool in helpers:
      check tool in nativeDeps
    for dep in registeredAuthoredNativeBuildDeps("pythonClickSource"):
      check dep in helpers
    for dep in nativeDeps:
      check not dep.startsWith("gcc")
      check not dep.startsWith("clang")
      check not dep.startsWith("python3")

  test "requires the catalog modules it imports":
    check registeredRuntimeDeps("pythonClickSource") == newSeq[string]()

  test "copies the module tree and writes the root command":
    let rows = registeredShellActions("pythonClickSource")
    check rows.len == 4
    check rows[0].command == "mkdir -p $out/bin $out/share/python-modules"
    check rows[1].command ==
      "cp -a $extracted/src/click $out/share/python-modules/"
    check rows[2].command.startsWith("printf '#!/bin/sh")
    check "../share/python-modules" in rows[2].command
    check rows[2].command.endsWith("> $out/bin/python-click")
    check rows[3].command == "chmod +x $out/bin/python-click"
