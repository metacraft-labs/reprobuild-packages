## The `libevent` from-source recipe.
##
## What these cases guard: the pinned release archive and its digest, the
## four libraries every build stages, and the `openssl` option -- that it
## is registered with the default nixpkgs and Spack use, and that each
## setting renders the configure flags it claims to.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

suite "libeventSource dependency contract":
  test "pins the upstream 2.1.13-stable release source distribution":
    let versions = registeredVersions("libeventSource")
    check versions.len == 1
    check versions[0].version == LibeventVersion
    check versions[0].sourceRevision == "release-2.1.13-stable"
    check versions[0].sourceUrl == LibeventSourceUrl
    check versions[0].sourceRepository ==
      "https://github.com/libevent/libevent.git"

    let fetch = registeredFetchSpec("libeventSource")
    check fetch.kind == dfkTarball
    check fetch.url == LibeventSourceUrl
    check fetch.url.endsWith(
      "/release-2.1.13-stable/libevent-2.1.13-stable.tar.gz")
    check fetch.hashAlg == dshaSha256
    check fetch.hashHex == LibeventSourceSha256
    check fetch.extractStrip == 1

  test "exports the four libraries every build installs":
    let artifacts = registeredArtifacts("libeventSource")
    check artifacts.mapIt(it.artifactName) ==
      @["libEvent", "libEventCore", "libEventExtra", "libEventPthreads"]
    for artifact in artifacts:
      check artifact.kind == dakLibrary

  test "configure tools are build-machine dependencies only":
    let authored = registeredAuthoredNativeBuildDeps("libeventSource")
    for tool in ["awk", "cmp", "diff", "sed", "grep", "pkg-config"]:
      check tool in authored
      check tool notin registeredBuildDeps("libeventSource")
      check tool notin registeredRuntimeDeps("libeventSource")
    let nativeDeps = registeredNativeBuildDeps("libeventSource")
    for tool in ["gcc", "make", "sh", "curl", "sha256sum", "tar", "cp",
                 "patchelf"]:
      check nativeDeps.anyIt(it.startsWith(tool))

  test "builds from the generated configure, not a regenerated one":
    let nativeDeps = registeredNativeBuildDeps("libeventSource")
    for absent in ["autoconf", "automake", "autoreconf", "libtool",
                   "doxygen"]:
      check not nativeDeps.anyIt(it.startsWith(absent))

  test "links the catalog's OpenSSL":
    check "openssl" in registeredBuildDeps("libeventSource")
    check "openssl" in registeredRuntimeDeps("libeventSource")

suite "libeventSource openssl option":
  test "is registered and on by default, as in nixpkgs and Spack":
    check LibeventOpensslConfigKey in registeredConfigKeys()
    check readConfigurable[bool](LibeventOpensslConfigKey)
    check libeventOpensslRequested()

  test "the default rendering leaves OpenSSL detection on":
    let options = libeventConfigureOptions()
    check options == libeventConfigureOptions(openssl = true)
    check "--disable-openssl" notin options

  test "turning it off disables OpenSSL explicitly":
    let options = libeventConfigureOptions(openssl = false)
    check "--disable-openssl" in options
    check options[0 ..< options.len - 1] == libeventConfigureOptions()

  test "both renderings skip the programs make install never installs":
    for openssl in [false, true]:
      let options = libeventConfigureOptions(openssl = openssl)
      for flag in ["--disable-samples", "--disable-libevent-regress",
                   "--disable-static", "--disable-dependency-tracking"]:
        check flag in options
