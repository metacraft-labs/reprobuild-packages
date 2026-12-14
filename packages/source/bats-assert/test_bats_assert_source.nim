## Contract tests for the `bats-assert` source recipe: the pinned tag and
## digest, the declared tools, the peer dependencies upstream names, and the
## install layout `bats_load_library` resolves.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

suite "bats-assert source recipe":
  test "pins the tag's GitHub archive by its digest":
    let spec = registeredFetchSpec("batsAssertSource")
    check spec.packageName == "batsAssertSource"
    # A tarball, which the custom-shell fetch downloads and checks; it
    # downloads a `gitUrl:` with curl too, which cannot fetch a clone URL.
    check spec.kind == dfkTarball
    check spec.url == BatsAssertArchiveUrl
    check spec.url == "https://github.com/" &
      "bats-core/bats-assert/archive/refs/tags/v2.2.4.tar.gz"
    check spec.gitRevision.len == 0
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "e305df20c4c36cba4570e10f1cd824efb1ae71d88b5ef474550781ebee04192f"
    # GitHub's tag archive has one top-level directory.
    check spec.extractStrip == 1

  test "records the release for update-source":
    let versions = registeredVersions("batsAssertSource")
    check versions.len == 1
    check versions[0].version == "2.2.4"
    check versions[0].sourceRevision == BatsAssertTag
    check versions[0].sourceUrl == BatsAssertArchiveUrl
    check versions[0].sourceRepository == BatsAssertRepository

  test "declares the tools its install steps run":
    check registeredAuthoredNativeBuildDeps("batsAssertSource") ==
      @BatsAssertNativeBuildDeps

  test "leaves its peer packages to the consumer, as Nixpkgs does":
    check registeredRuntimeDeps("batsAssertSource").len == 0
    check BatsAssertPeerPackages.len == 2
    check BatsAssertPeerPackages[0].startsWith("bats-core ")
    check BatsAssertPeerPackages[1].startsWith("bats-support ")

  test "installs load.bash and src beside bats-support":
    check BatsAssertInstallDir == "usr/lib/bats/bats-assert"
    let rows = registeredShellActions("batsAssertSource")
    check rows.len == 2
    check rows.allIt(it.packageName == "batsAssertSource")
    check rows.allIt(it.artifactName == "batsAssertLibrary")
    check rows[0].command ==
      "mkdir -p \"$out/usr/lib/bats/bats-assert\" && " &
      "cp -R load.bash src \"$out/usr/lib/bats/bats-assert/\""
    check rows[1].command ==
      "mkdir -p \"$out/share\" && " &
      "ln -sf \"../usr/lib/bats/bats-assert/load.bash\" " &
      "\"$out/share/batsAssertLibrary\""

  test "publishes one files member":
    let artifacts = registeredArtifacts("batsAssertSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "batsAssertLibrary"
    check artifacts[0].kind == dakFiles
