## Contract test for the from-source `libxmlbSource` recipe.

import std/unittest

import repro_project_dsl

import ./repro

suite "libxmlbSource from-source recipe":
  test "pins the libxmlb 0.3.21 release tarball":
    let spec = registeredFetchSpec("libxmlbSource")
    check spec.packageName == "libxmlbSource"
    check spec.kind == dfkTarball
    check spec.url == LibxmlbSourceUrl
    check spec.hashAlg == dshaSha256
    check spec.hashHex.len == 64
    check spec.hashHex == LibxmlbSourceHash
    check spec.extractStrip == 1

  test "declares glib2, xz, zstd build dependencies":
    for dep in ["glib2 >=2.56", "xz", "zstd"]:
      check dep in registeredBuildDeps("libxmlbSource")
    let arts = registeredArtifacts("libxmlbSource")
    check arts.len == 1
    check arts[0].artifactName == "libXmlb"
    check arts[0].kind == dakLibrary
