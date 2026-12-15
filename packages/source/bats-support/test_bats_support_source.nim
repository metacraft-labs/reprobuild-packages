## Contract tests for the `bats-support` source recipe: the pinned tag and
## digest, the declared tools, and the install layout `bats_load_library`
## resolves.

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

suite "bats-support source recipe":
  test "pins the tag's GitHub archive by its digest":
    let spec = registeredFetchSpec("batsSupportSource")
    check spec.packageName == "batsSupportSource"
    # A tarball, which the custom-shell fetch downloads and checks; it
    # downloads a `gitUrl:` with curl too, which cannot fetch a clone URL.
    check spec.kind == dfkTarball
    check spec.url == BatsSupportArchiveUrl
    check spec.url == "https://github.com/" &
      "bats-core/bats-support/archive/refs/tags/v0.3.0.tar.gz"
    check spec.gitRevision.len == 0
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "7815237aafeb42ddcc1b8c698fc5808026d33317d8701d5ec2396e9634e2918f"
    # GitHub's tag archive has one top-level directory.
    check spec.extractStrip == 1

  test "records the release for update-source":
    let versions = registeredVersions("batsSupportSource")
    check versions.len == 1
    check versions[0].version == "0.3.0"
    check versions[0].sourceRevision == BatsSupportTag
    check versions[0].sourceUrl == BatsSupportArchiveUrl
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
    when defined(reproProviderMode):
      # Under `-d:reproProviderMode` the engine's `collectBuildStatements`
      # (reprobuild `macros_b.nim`) wraps executable and library members in
      # `beginBuildContext`, but not a `files` member, so its `shell` rows
      # are recorded against the package-level frame with an empty artifact
      # name. Either is accepted, so the check holds once the engine names
      # the member; the provider's action synthesis reads the rows by
      # package and does not use the name.
      check rows.allIt(it.artifactName in ["", "batsSupportLibrary"])
    else:
      check rows.allIt(it.artifactName == "batsSupportLibrary")
    check rows[0].command ==
      "mkdir -p \"$out/usr/lib/bats/bats-support\" && " &
      "cp -R load.bash src \"$out/usr/lib/bats/bats-support/\" || exit 1"
    check rows[1].command ==
      "mkdir -p \"$out/share\" && " &
      "ln -sf \"../usr/lib/bats/bats-support/load.bash\" " &
      "\"$out/share/batsSupportLibrary\" || exit 1"

  test "publishes one files member":
    let artifacts = registeredArtifacts("batsSupportSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "batsSupportSource"
    check artifacts[0].artifactName == "batsSupportLibrary"
    check artifacts[0].kind == dakFiles

  test "names each coreutils command, never the unrealized coreutils":
    # The catalog's `coreutils` identity declares no realization, so a
    # hermetic build (`--tool-provisioning=nix`) could not resolve it.
    for dep in registeredNativeBuildDeps("batsSupportSource") &
        registeredRuntimeDeps("batsSupportSource"):
      check not dep.startsWith("coreutils")

  test "each step fails, under the engine's `set -e`, when a command fails":
    # A failure early in an `&&` list does not stop a `set -e` script; each
    # step ends with `|| exit 1` so that it does.
    let codes = failsWhenOutIsAFile("batsSupportSource")
    check codes.len == registeredShellActions("batsSupportSource").len
    for code in codes:
      check code != 0
