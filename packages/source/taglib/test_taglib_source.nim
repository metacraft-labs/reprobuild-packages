## Contract test for the `taglibSource` recipe: the pinned release, the two
## shared libraries, the vendored-utfcpp patch and the `withZlib` option.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

suite "taglibSource recipe contract":
  test "pins the upstream 2.3.2 release tarball":
    let versions = registeredVersions("taglibSource")
    check versions.len == 1
    check versions[0].version == TaglibVersion
    check versions[0].sourceRevision == "v2.3.2"
    check versions[0].sourceUrl == TaglibSourceUrl

    let fetch = registeredFetchSpec("taglibSource")
    check fetch.kind == dfkTarball
    check fetch.url == "https://taglib.org/releases/taglib-2.3.2.tar.gz"
    check fetch.hashAlg == dshaSha256
    check fetch.hashHex ==
      "3ca2d8afaa7f1cf7f6ed10e511ebc368bfacd6dcaa3dbfa690b89e502e8963dc"
    check fetch.extractStrip == 1

  test "exports libtag and its C binding":
    let names = registeredArtifacts("taglibSource").mapIt(it.artifactName)
    check names.len == 2
    check "libtag" in names
    check "libtag_c" in names

  test "builds shared libraries with the C binding and no test suite":
    let opts = taglibCmakeOptions()
    for flag in ["BUILD_SHARED_LIBS=ON", "BUILD_BINDINGS=ON",
                 "BUILD_TESTING=OFF", "WITH_ZLIB=ON"]:
      check flag in opts

  test "uses only the vendored utfcpp, and checks that the patch applied":
    check "CMAKE_DISABLE_FIND_PACKAGE_utf8cpp=ON" in taglibCmakeOptions()
    check "3rdparty/utfcpp/source NO_DEFAULT_PATH" in TaglibUtfcppPatch
    check "grep -q" in TaglibUtfcppPatch
    check "src/3rdparty/utfcpp/source/utf8.h" in TaglibUtfcppPatch

  test "withZlib defaults on and renders WITH_ZLIB":
    check TaglibWithZlibConfigKey in registeredConfigKeys()
    check taglibWithZlibRequested()
    check "WITH_ZLIB=OFF" in taglibCmakeOptions(withZlib = false)
    check registeredBuildDeps("taglibSource").anyIt(it.startsWith("zlib"))
