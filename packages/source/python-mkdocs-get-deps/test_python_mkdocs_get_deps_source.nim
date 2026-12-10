## The `python-mkdocs-get-deps` recipe: the PyPI sdist of 0.2.2, copied as a
## module tree without pip and published through a command that prints the
## tree's root.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

const
  ExpectedUrl =
    "https://files.pythonhosted.org/packages/ce/25/b3cccb187655b9393572bde9b09261d267c3bf2f2cdabe347673be5976a6/mkdocs_get_deps-0.2.2.tar.gz"
  ExpectedHash =
    "8ee8d5f316cdbbb2834bc1df6e69c08fe769a83e040060de26d3c19fad3599a1"

suite "python-mkdocs-get-deps source recipe":
  test "pins the PyPI sdist by the digest PyPI publishes":
    let spec = registeredFetchSpec("pythonMkdocsGetDepsSource")
    check spec.url == ExpectedUrl
    check spec.hashHex == ExpectedHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1
    let versions = registeredVersions("pythonMkdocsGetDepsSource")
    check versions.len == 1
    check versions[0].version == "0.2.2"
    check versions[0].sourceRevision == "0.2.2"
    check versions[0].sourceUrl == ExpectedUrl
    check versions[0].sourceRepository == "https://github.com/mkdocs/get-deps"

  test "publishes the module-root command":
    let artifacts = registeredArtifacts("pythonMkdocsGetDepsSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "python-mkdocs-get-deps"
    check artifacts[0].kind == dakExecutable

  test "declares its shell helpers and no toolchain":
    # Pure Python copied into place: a compiler or an interpreter here would
    # mean the module had grown an extension and stopped being this recipe.
    const helpers = ["sh", "mkdir", "cp", "chmod"]
    let nativeDeps = registeredNativeBuildDeps("pythonMkdocsGetDepsSource")
    for tool in helpers:
      check tool in nativeDeps
    for dep in registeredAuthoredNativeBuildDeps("pythonMkdocsGetDepsSource"):
      check dep in helpers
    for dep in nativeDeps:
      check not dep.startsWith("gcc")
      check not dep.startsWith("clang")
      check not dep.startsWith("python3")

  test "requires the catalog modules it imports":
    check registeredRuntimeDeps("pythonMkdocsGetDepsSource") == @["python-mergedeep", "python-platformdirs", "python-pyyaml"]

  test "copies the module tree and writes the root command":
    let rows = registeredShellActions("pythonMkdocsGetDepsSource")
    check rows.len == 4
    check rows[0].command == "mkdir -p $out/bin $out/share/python-modules"
    check rows[1].command ==
      "cp -a $extracted/mkdocs_get_deps $out/share/python-modules/"
    check rows[2].command.startsWith("printf '#!/bin/sh")
    check "../share/python-modules" in rows[2].command
    check rows[2].command.endsWith("> $out/bin/python-mkdocs-get-deps")
    check rows[3].command == "chmod +x $out/bin/python-mkdocs-get-deps"
