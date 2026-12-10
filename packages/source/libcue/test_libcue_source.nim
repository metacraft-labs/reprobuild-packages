## Contract test for the `libcueSource` recipe: the pinned tag archive, the
## shared-library export and the parser generators it declares.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

suite "libcueSource recipe contract":
  test "pins the upstream v2.4.4 tag archive":
    let versions = registeredVersions("libcueSource")
    check versions.len == 1
    check versions[0].version == LibcueVersion
    check versions[0].sourceRevision == "v2.4.4"
    check versions[0].sourceUrl == LibcueSourceUrl

    let fetch = registeredFetchSpec("libcueSource")
    check fetch.kind == dfkTarball
    check fetch.url ==
      "https://github.com/lipnitsk/libcue/archive/refs/tags/v2.4.4.tar.gz"
    check fetch.hashAlg == dshaSha256
    check fetch.hashHex ==
      "d972a35ef525c2d8aacc6d8dd47ac9379d9abf8166cdae93b2e385f287476918"
    check fetch.extractStrip == 1

  test "exports the libcue library":
    let names = registeredArtifacts("libcueSource").mapIt(it.artifactName)
    check names == @["libcue"]

  test "builds the shared library, not upstream's static default":
    check "BUILD_SHARED_LIBS=ON" in LibcueCmakeOptions

  test "declares the parser generators and a C++ compiler":
    let deps = registeredNativeBuildDeps("libcueSource")
    for tool in ["cmake ", "ninja ", "gcc ", "bison ", "flex "]:
      check deps.anyIt(it.startsWith(tool))
