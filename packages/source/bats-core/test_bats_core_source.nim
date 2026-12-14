## Contract tests for the `bats-core` source recipe: the pinned tag and
## digest, upstream's install script and its arguments, and the declared
## build and runtime dependencies.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

suite "bats-core source recipe":
  test "pins the tag's GitHub archive by its digest":
    let spec = registeredFetchSpec("batsCoreSource")
    check spec.packageName == "batsCoreSource"
    # A tarball, which the custom-shell fetch downloads and checks; it
    # downloads a `gitUrl:` with curl too, which cannot fetch a clone URL.
    check spec.kind == dfkTarball
    check spec.url == BatsCoreArchiveUrl
    check spec.url == "https://github.com/" &
      "bats-core/bats-core/archive/refs/tags/v1.14.0.tar.gz"
    check spec.gitRevision.len == 0
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "bb537b70b15b732f6d8827dd6578e3d8ce166636ce1f18ea9a074184fcce9177"
    # GitHub's tag archive has one top-level directory.
    check spec.extractStrip == 1

  test "records the release for update-source":
    let versions = registeredVersions("batsCoreSource")
    check versions.len == 1
    check versions[0].version == "1.14.0"
    check versions[0].sourceRevision == BatsCoreTag
    check versions[0].sourceUrl == BatsCoreArchiveUrl
    check versions[0].sourceRepository == BatsCoreRepository

  test "installs with upstream's install.sh into the usr tree":
    let rows = registeredShellActions("batsCoreSource")
    check rows.len == 2
    check rows.allIt(it.packageName == "batsCoreSource")
    check rows.allIt(it.artifactName == "bats")
    # Run through `bash`, which is declared, rather than the `env bash`
    # shebang; prefix first, upstream's default base libdir second.
    check rows[0].command == "bash ./install.sh \"$out/usr\" lib"
    check rows[1].command ==
      "mkdir -p \"$out/bin\" && ln -sf ../usr/bin/bats \"$out/bin/bats\""

  test "declares bash for install.sh and coreutils for install":
    check registeredAuthoredNativeBuildDeps("batsCoreSource") ==
      @BatsCoreNativeBuildDeps
    for dep in registeredNativeBuildDeps("batsCoreSource"):
      # No build system drives this package.
      for absent in ["make", "cmake", "meson", "cargo", "gcc"]:
        check not dep.startsWith(absent)

  test "depends at run time on what the scripts always run":
    check registeredRuntimeDeps("batsCoreSource") == @BatsCoreRuntimeDeps
    # `bats` refuses to run under a Bash older than 3.2.
    check "bash >=3.2" in registeredRuntimeDeps("batsCoreSource")

  test "publishes the bats command":
    let artifacts = registeredArtifacts("batsCoreSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "batsCoreSource"
    check artifacts[0].artifactName == "bats"
    check artifacts[0].kind == dakExecutable
