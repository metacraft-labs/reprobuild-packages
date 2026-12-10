## Contract tests for the bzip3 source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

suite "bzip3Source source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("bzip3Source")
    check spec.url == Bzip3SourceUrl
    check spec.url.startsWith(Bzip3SourceRepository & "/releases/download/")
    check spec.url.endsWith("/bzip3-" & Bzip3Version & ".tar.xz")
    check spec.hashHex == Bzip3SourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("bzip3Source")
    check versions.len == 1
    check versions[0].version == Bzip3Version
    check versions[0].sourceRevision == Bzip3Version
    check versions[0].sourceRepository == Bzip3SourceRepository

  test "builds portable code, as nixpkgs does":
    let options = bzip3ConfigureOptions()
    check "--disable-arch-native" in options
    check not options.anyIt("march" in it)

  test "declares the tools the generated configure runs":
    let deps = registeredNativeBuildDeps("bzip3Source")
    for tool in ["make", "gcc >=11", "pkg-config", "awk", "sed", "grep",
                 "cmp", "diff", "patchelf"]:
      check tool in deps
    # The release tarball carries a generated configure.
    for absent in ["autoconf", "automake", "libtool"]:
      check absent notin deps

  test "publishes the command and the library":
    let artifacts = registeredArtifacts("bzip3Source")
    check artifacts.len == 2
    for artifact in artifacts:
      check artifact.packageName == "bzip3Source"
      case artifact.artifactName
      of "bzip3": check artifact.kind == dakExecutable
      of "libbzip3": check artifact.kind == dakLibrary
      else: check false
