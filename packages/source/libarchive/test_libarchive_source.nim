## Contract test for the from-source `libarchiveSource` recipe.

import std/unittest

import repro_project_dsl

import ./repro

suite "libarchiveSource from-source recipe":
  test "pins the libarchive 3.7.7 release tarball":
    let spec = registeredFetchSpec("libarchiveSource")
    check spec.packageName == "libarchiveSource"
    check spec.kind == dfkTarball
    check spec.url == LibarchiveSourceUrl
    check spec.hashAlg == dshaSha256
    check spec.hashHex.len == 64
    check spec.hashHex == LibarchiveSourceHash
    check spec.extractStrip == 1

  test "declares compression deps and library artifact":
    for dep in ["zlib", "bzip2", "xz", "zstd", "lz4 >=1.9", "openssl",
                "libxml2"]:
      check dep in registeredBuildDeps("libarchiveSource")
    let arts = registeredArtifacts("libarchiveSource")
    check arts.len == 1
    check arts[0].artifactName == "libArchive"
    check arts[0].kind == dakLibrary
