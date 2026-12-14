## Contract tests for the `shunit2` source recipe: the pinned tag and digest,
## the single installed file, and the declared dependencies.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

suite "shunit2 source recipe":
  test "pins the tag's GitHub archive by its digest":
    let spec = registeredFetchSpec("shunit2Source")
    check spec.packageName == "shunit2Source"
    # A tarball, which the custom-shell fetch downloads and checks; it
    # downloads a `gitUrl:` with curl too, which cannot fetch a clone URL.
    check spec.kind == dfkTarball
    check spec.url == Shunit2ArchiveUrl
    check spec.url == "https://github.com/" &
      "kward/shunit2/archive/refs/tags/v2.1.8.tar.gz"
    check spec.gitRevision.len == 0
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "b2fed28ba7282e4878640395284e43f08a029a6c27632df73267c8043c71b60c"
    # GitHub's tag archive has one top-level directory.
    check spec.extractStrip == 1

  test "records the release for update-source":
    let versions = registeredVersions("shunit2Source")
    check versions.len == 1
    check versions[0].version == "2.1.8"
    check versions[0].sourceRevision == Shunit2Tag
    check versions[0].sourceUrl == Shunit2ArchiveUrl
    check versions[0].sourceRepository == Shunit2Repository

  test "installs the one file, unmodified and executable, on PATH":
    let rows = registeredShellActions("shunit2Source")
    check rows.len == 2
    check rows.allIt(it.artifactName == "shunit2")
    check rows[0].command ==
      "mkdir -p \"$out/usr/bin\" && cp shunit2 \"$out/usr/bin/shunit2\" && " &
      "chmod 0755 \"$out/usr/bin/shunit2\""
    # No step edits the file: no sed, patch or substitution.
    for row in rows:
      check "sed " notin row.command
      check "patch" notin row.command

  test "declares its tools and the commands the framework runs":
    check registeredAuthoredNativeBuildDeps("shunit2Source") ==
      @Shunit2NativeBuildDeps
    check registeredRuntimeDeps("shunit2Source") == @Shunit2RuntimeDeps

  test "publishes the shunit2 file as the package's command":
    let artifacts = registeredArtifacts("shunit2Source")
    check artifacts.len == 1
    check artifacts[0].artifactName == "shunit2"
    check artifacts[0].kind == dakExecutable
