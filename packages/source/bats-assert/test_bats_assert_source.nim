## Contract tests for the `bats-assert` source recipe: the pinned tag and
## digest, the declared tools, the peer dependencies upstream names, and the
## install layout `bats_load_library` resolves.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

suite "bats-assert source recipe":
  test "pins the upstream tag as a git archive":
    let spec = registeredFetchSpec("batsAssertSource")
    check spec.packageName == "batsAssertSource"
    check spec.kind == dfkGitArchive
    check spec.url == "https://github.com/bats-core/bats-assert.git"
    check spec.gitRevision == "v2.2.4"
    check spec.hashAlg == dshaSha256
    check spec.hashHex == BatsAssertArchiveSha256
    check spec.hashHex.len == 64
    check spec.extractStrip == 0

  test "records the release for update-source":
    let versions = registeredVersions("batsAssertSource")
    check versions.len == 1
    check versions[0].version == "2.2.4"
    check versions[0].sourceRevision == BatsAssertTag
    check versions[0].sourceUrl == BatsAssertGitUrl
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
