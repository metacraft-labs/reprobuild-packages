## Contract tests for the `shellspec` source recipe: the pinned tag and
## digest, upstream's `make install` and its one knob, and the declared
## dependencies.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

suite "shellspec source recipe":
  test "pins the tag's GitHub archive by its digest":
    let spec = registeredFetchSpec("shellspecSource")
    check spec.packageName == "shellspecSource"
    # A tarball, which the custom-shell fetch downloads and checks; it
    # downloads a `gitUrl:` with curl too, which cannot fetch a clone URL.
    check spec.kind == dfkTarball
    check spec.url == ShellspecArchiveUrl
    check spec.url == "https://github.com/" &
      "shellspec/shellspec/archive/refs/tags/0.28.1.tar.gz"
    check spec.gitRevision.len == 0
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "400d835466429a5fe6c77a62775a9173729d61dd43e05dfa893e8cf6cb511783"
    # GitHub's tag archive has one top-level directory.
    check spec.extractStrip == 1

  test "records the release for update-source":
    let versions = registeredVersions("shellspecSource")
    check versions.len == 1
    check versions[0].version == "0.28.1"
    check versions[0].sourceRevision == ShellspecTag
    check versions[0].sourceUrl == ShellspecArchiveUrl
    check versions[0].sourceRepository == ShellspecRepository

  test "installs with upstream's Makefile under the usr tree":
    let rows = registeredShellActions("shellspecSource")
    check rows.len == 2
    check rows.allIt(it.artifactName == "shellspec")
    check rows[0].command == "make install PREFIX=\"$out/usr\""
    # The launcher reaches `../lib/shellspec`, so LIBDIR is never moved.
    for row in rows:
      check "LIBDIR" notin row.command
      check "BINDIR" notin row.command

  test "declares make, find and coreutils for the install target":
    check registeredAuthoredNativeBuildDeps("shellspecSource") ==
      @ShellspecNativeBuildDeps
    check registeredRuntimeDeps("shellspecSource") == @ShellspecRuntimeDeps

  test "publishes the shellspec command":
    let artifacts = registeredArtifacts("shellspecSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "shellspec"
    check artifacts[0].kind == dakExecutable
