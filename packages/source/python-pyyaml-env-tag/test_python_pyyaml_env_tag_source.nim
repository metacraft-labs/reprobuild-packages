## The `python-pyyaml-env-tag` recipe: the PyPI sdist of 1.1, copied as a
## module tree without pip and published through a command that prints the
## tree's root.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

const
  ExpectedUrl =
    "https://files.pythonhosted.org/packages/eb/2e/79c822141bfd05a853236b504869ebc6b70159afc570e1d5a20641782eaa/pyyaml_env_tag-1.1.tar.gz"
  ExpectedHash =
    "2eb38b75a2d21ee0475d6d97ec19c63287a7e140231e4214969d0eac923cd7ff"

suite "python-pyyaml-env-tag source recipe":
  test "pins the PyPI sdist by the digest PyPI publishes":
    let spec = registeredFetchSpec("pythonPyyamlEnvTagSource")
    check spec.url == ExpectedUrl
    check spec.hashHex == ExpectedHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1
    let versions = registeredVersions("pythonPyyamlEnvTagSource")
    check versions.len == 1
    check versions[0].version == "1.1"
    check versions[0].sourceRevision == "1.1"
    check versions[0].sourceUrl == ExpectedUrl
    check versions[0].sourceRepository == "https://github.com/waylan/pyyaml-env-tag"

  test "publishes the module-root command":
    let artifacts = registeredArtifacts("pythonPyyamlEnvTagSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "python-pyyaml-env-tag"
    check artifacts[0].kind == dakExecutable

  test "declares its shell helpers and no toolchain":
    # Pure Python copied into place: a compiler or an interpreter here would
    # mean the module had grown an extension and stopped being this recipe.
    const helpers = ["sh", "mkdir", "cp", "chmod"]
    let nativeDeps = registeredNativeBuildDeps("pythonPyyamlEnvTagSource")
    for tool in helpers:
      check tool in nativeDeps
    for dep in registeredAuthoredNativeBuildDeps("pythonPyyamlEnvTagSource"):
      check dep in helpers
    for dep in nativeDeps:
      check not dep.startsWith("gcc")
      check not dep.startsWith("clang")
      check not dep.startsWith("python3")

  test "requires the catalog modules it imports":
    check registeredRuntimeDeps("pythonPyyamlEnvTagSource") == @["python-pyyaml"]

  test "copies the module tree and writes the root command":
    let rows = registeredShellActions("pythonPyyamlEnvTagSource")
    check rows.len == 4
    check rows[0].command == "mkdir -p $out/bin $out/share/python-modules"
    check rows[1].command ==
      "cp -a $extracted/yaml_env_tag.py $out/share/python-modules/"
    check rows[2].command.startsWith("printf '#!/bin/sh")
    check "../share/python-modules" in rows[2].command
    check rows[2].command.endsWith("> $out/bin/python-pyyaml-env-tag")
    check rows[3].command == "chmod +x $out/bin/python-pyyaml-env-tag"
