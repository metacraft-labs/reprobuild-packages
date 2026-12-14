## Contract tests for the `bats-support` source recipe: the pinned tag and
## digest, the declared tools, and the install layout `bats_load_library`
## resolves.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

suite "bats-support source recipe":
  test "pins the upstream tag as a git archive":
    let spec = registeredFetchSpec("batsSupportSource")
    check spec.packageName == "batsSupportSource"
    check spec.kind == dfkGitArchive
    check spec.url == "https://github.com/bats-core/bats-support.git"
    check spec.gitRevision == "v0.3.0"
    check spec.hashAlg == dshaSha256
    check spec.hashHex == BatsSupportArchiveSha256
    check spec.hashHex.len == 64
    # `git archive` has no top-level directory to strip.
    check spec.extractStrip == 0

  test "records the release for update-source":
    let versions = registeredVersions("batsSupportSource")
    check versions.len == 1
    check versions[0].version == "0.3.0"
    check versions[0].sourceRevision == BatsSupportTag
    check versions[0].sourceUrl == BatsSupportGitUrl
    check versions[0].sourceRepository == BatsSupportRepository

  test "declares the tools its install steps run, and no runtime dependency":
    check registeredAuthoredNativeBuildDeps("batsSupportSource") ==
      @BatsSupportNativeBuildDeps
    # Upstream declares none (its package.json has no dependencies).
    check registeredRuntimeDeps("batsSupportSource").len == 0

  test "installs load.bash and src under bats' default BATS_LIB_PATH":
    check BatsSupportInstallDir == "usr/lib/bats/bats-support"
    let rows = registeredShellActions("batsSupportSource")
    check rows.len == 2
    check rows.allIt(it.packageName == "batsSupportSource")
    check rows.allIt(it.artifactName == "batsSupportLibrary")
    check rows[0].command ==
      "mkdir -p \"$out/usr/lib/bats/bats-support\" && " &
      "cp -R load.bash src \"$out/usr/lib/bats/bats-support/\""
    check rows[1].command ==
      "mkdir -p \"$out/share\" && " &
      "ln -sf \"../usr/lib/bats/bats-support/load.bash\" " &
      "\"$out/share/batsSupportLibrary\""

  test "publishes one files member":
    let artifacts = registeredArtifacts("batsSupportSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "batsSupportSource"
    check artifacts[0].artifactName == "batsSupportLibrary"
    check artifacts[0].kind == dakFiles
