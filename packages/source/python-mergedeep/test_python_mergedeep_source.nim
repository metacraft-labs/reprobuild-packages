## The `python-mergedeep` recipe: the PyPI sdist of 1.3.4, copied as a module
## tree without pip and published through a command that prints the tree's
## root.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

const
  ExpectedUrl =
    "https://files.pythonhosted.org/packages/3a/41/580bb4006e3ed0361b8151a01d324fb03f420815446c7def45d02f74c270/mergedeep-1.3.4.tar.gz"
  ExpectedHash =
    "0096d52e9dad9939c3d975a774666af186eda617e6ca84df4c94dec30004f2a8"

suite "python-mergedeep source recipe":
  test "pins the PyPI sdist by the digest PyPI publishes":
    let spec = registeredFetchSpec("pythonMergedeepSource")
    check spec.url == ExpectedUrl
    check spec.hashHex == ExpectedHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1
    let versions = registeredVersions("pythonMergedeepSource")
    check versions.len == 1
    check versions[0].version == "1.3.4"
    check versions[0].sourceRevision == "1.3.4"
    check versions[0].sourceUrl == ExpectedUrl
    check versions[0].sourceRepository == "https://github.com/clarketm/mergedeep"

  test "publishes the module-root command":
    let artifacts = registeredArtifacts("pythonMergedeepSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "python-mergedeep"
    check artifacts[0].kind == dakExecutable

  test "declares its shell helpers and no toolchain":
    # Pure Python copied into place: a compiler or an interpreter here would
    # mean the module had grown an extension and stopped being this recipe.
    const helpers = ["sh", "mkdir", "cp", "chmod"]
    let nativeDeps = registeredNativeBuildDeps("pythonMergedeepSource")
    for tool in helpers:
      check tool in nativeDeps
    for dep in registeredAuthoredNativeBuildDeps("pythonMergedeepSource"):
      check dep in helpers
    for dep in nativeDeps:
      check not dep.startsWith("gcc")
      check not dep.startsWith("clang")
      check not dep.startsWith("python3")

  test "requires the catalog modules it imports":
    check registeredRuntimeDeps("pythonMergedeepSource") == newSeq[string]()

  test "copies the module tree and writes the root command":
    let rows = registeredShellActions("pythonMergedeepSource")
    check rows.len == 4
    check rows[0].command == "mkdir -p $out/bin $out/share/python-modules"
    check rows[1].command ==
      "cp -a $extracted/mergedeep $out/share/python-modules/"
    check rows[2].command.startsWith("printf '#!/bin/sh")
    check "../share/python-modules" in rows[2].command
    check rows[2].command.endsWith("> $out/bin/python-mergedeep")
    check rows[3].command == "chmod +x $out/bin/python-mergedeep"
