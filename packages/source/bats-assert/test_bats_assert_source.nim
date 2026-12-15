## Contract tests for the `bats-assert` source recipe: the pinned tag and
## digest, the declared tools, the peer dependencies upstream names, and the
## install layout `bats_load_library` resolves.

import std/[os, sequtils, strutils, tempfiles, unittest]

import repro_core/ambient_execution

import repro_project_dsl

import ./repro


proc failsWhenOutIsAFile(packageName: string): seq[int] =
  ## Runs each of `packageName`'s shell actions as the engine runs a step
  ## (`set -e; <step>; touch <stamp>`, here `true` for the stamp), with
  ## every directory under `$out` it creates blocked by a regular file, and
  ## returns the exit statuses: none may be zero.
  let root = createTempDir("repro-step-", "")
  defer: removeDir(root)
  let source = root / "source"
  let prefix = root / "out"
  createDir(source)
  writeFile(source / "load.bash", "")
  createDir(source / "src")
  createDir(prefix)
  for blocked in ["usr", "share", "bin"]:
    writeFile(prefix / blocked, "")
  let shell = uncontrolledFindExe("sh")
  doAssert shell.len > 0, "sh is not on PATH"
  for action in registeredShellActions(packageName):
    let script = dslPortSubstituteShellPlaceholders(
      action.command, "", source, prefix)
    result.add(uncontrolledExecArgvEx([shell, "-c",
      "set -e; " & script & "; true"], workingDir = source).exitCode)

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
    when defined(reproProviderMode):
      # Under `-d:reproProviderMode` the engine's `collectBuildStatements`
      # (reprobuild `macros_b.nim`) wraps executable and library members in
      # `beginBuildContext`, but not a `files` member, so its `shell` rows
      # are recorded against the package-level frame with an empty artifact
      # name. Either is accepted, so the check holds once the engine names
      # the member; the provider's action synthesis reads the rows by
      # package and does not use the name.
      check rows.allIt(it.artifactName in ["", "batsAssertLibrary"])
    else:
      check rows.allIt(it.artifactName == "batsAssertLibrary")
    check rows[0].command ==
      "mkdir -p \"$out/usr/lib/bats/bats-assert\" && " &
      "cp -R load.bash src \"$out/usr/lib/bats/bats-assert/\" || exit 1"
    check rows[1].command ==
      "mkdir -p \"$out/share\" && " &
      "ln -sf \"../usr/lib/bats/bats-assert/load.bash\" " &
      "\"$out/share/batsAssertLibrary\" || exit 1"

  test "publishes one files member":
    let artifacts = registeredArtifacts("batsAssertSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "batsAssertLibrary"
    check artifacts[0].kind == dakFiles

  test "names each coreutils command, never the unrealized coreutils":
    # The catalog's `coreutils` identity declares no realization, so a
    # hermetic build (`--tool-provisioning=nix`) could not resolve it.
    for dep in registeredNativeBuildDeps("batsAssertSource") &
        registeredRuntimeDeps("batsAssertSource"):
      check not dep.startsWith("coreutils")

  test "each step fails, under the engine's `set -e`, when a command fails":
    # A failure early in an `&&` list does not stop a `set -e` script; each
    # step ends with `|| exit 1` so that it does.
    let codes = failsWhenOutIsAFile("batsAssertSource")
    check codes.len == registeredShellActions("batsAssertSource").len
    for code in codes:
      check code != 0
