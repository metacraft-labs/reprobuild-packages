## Contract test for the from-source `lz4Source` recipe.

import std/unittest

import repro_project_dsl

import ./repro

suite "lz4Source from-source recipe":
  test "pins the lz4 1.10.0 release tarball":
    let spec = registeredFetchSpec("lz4Source")
    check spec.packageName == "lz4Source"
    check spec.kind == dfkTarball
    check spec.url == Lz4SourceUrl
    check spec.hashAlg == dshaSha256
    check spec.hashHex.len == 64
    check spec.hashHex == Lz4SourceHash
    check spec.extractStrip == 1

  test "declares library and executable artifacts":
    let arts = registeredArtifacts("lz4Source")
    check arts.len == 2
