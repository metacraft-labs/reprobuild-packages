## Contract tests for the lhasa source recipe.

import std/[strutils, unittest]

import repro_project_dsl

import ./repro

suite "lhasaSource source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("lhasaSource")
    check spec.url == LhasaSourceUrl
    check spec.url.endsWith("/lhasa-" & LhasaVersion & ".tar.gz")
    check spec.hashHex == LhasaSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("lhasaSource")
    check versions.len == 1
    check versions[0].version == LhasaVersion
    check versions[0].sourceRevision == "v" & LhasaVersion
    check versions[0].sourceRepository == LhasaSourceRepository

  test "configures with upstream's defaults, as nixpkgs does":
    check LhasaConfigureOptions.len == 0

  test "declares the tools the generated configure runs":
    let deps = registeredNativeBuildDeps("lhasaSource")
    for tool in ["make", "gcc >=11", "awk", "sed", "grep", "cmp", "diff",
                 "patchelf"]:
      check tool in deps
    check registeredBuildDeps("lhasaSource").len == 0

  test "publishes the lha command and liblhasa":
    let artifacts = registeredArtifacts("lhasaSource")
    check artifacts.len == 2
    for artifact in artifacts:
      check artifact.packageName == "lhasaSource"
      case artifact.artifactName
      of "lha": check artifact.kind == dakExecutable
      of "liblhasa": check artifact.kind == dakLibrary
      else: check false
