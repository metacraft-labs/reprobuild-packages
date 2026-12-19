## Contract tests for the `shunit2` source recipe: the pinned tag and digest,
## the single installed file, and the declared dependencies.

import std/[os, sequtils, strutils, tempfiles, unittest]

import repro_core/ambient_execution

import repro_project_dsl

import ./repro

const
  StubShunit2 = "#! /bin/sh\n" & Shunit2ExprLine & "\n" &
    Shunit2EgrepLine & "\\\n" &
    "  |command sed 's/x/y/' \\\n" & Shunit2XargsLine & "\n" &
    "exit 0\n"
    ## The lines of upstream's `shunit2` the install step edits, as
    ## upstream writes them, between others it leaves alone.
  StubInstalled = "#! /bin/sh\n" & Shunit2ExprCheckLine & "\n" &
    Shunit2GrepLine & "\\\n" &
    "  |command sed 's/x/y/' \\\n" & Shunit2CatLine & "\n" &
    "exit 0\n"

proc install(root, upstream: string): tuple[output: string, code: int] =
  ## Runs the recipe's install action over `upstream` as `shunit2`, with
  ## `$out` being `<root>/out`.
  createDir(root / "source")
  writeFile(root / "source" / "shunit2", upstream)
  let shell = uncontrolledFindExe("sh")
  doAssert shell.len > 0, "sh is not on PATH"
  let script = dslPortSubstituteShellPlaceholders(Shunit2InstallCommand, "",
    root / "source", root / "out")
  # As the engine runs a step: `set -e; <step>; touch <stamp>`, where a
  # failure early in an `&&` list does not stop the script.
  let run = uncontrolledExecArgvEx([shell, "-c",
      "set -e; " & script & "; true"],
    workingDir = root / "source")
  (run.output, run.exitCode)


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

  test "installs upstream's file with its three line edits, on PATH":
    let rows = registeredShellActions("shunit2Source")
    check rows.len == 2
    check rows.allIt(it.artifactName == "shunit2")
    check rows[0].command == Shunit2InstallCommand
    let root = createTempDir("repro-shunit2-", "")
    defer: removeDir(root)
    let run = install(root, StubShunit2)
    check run.code == 0
    check readFile(root / "out" / "usr" / "bin" / "shunit2") == StubInstalled
    check fpUserExec in getFilePermissions(
      root / "out" / "usr" / "bin" / "shunit2")

  test "fails the install unless each edited line occurs exactly once":
    for broken in [StubShunit2.replace(Shunit2XargsLine & "\n", ""),
                   StubShunit2.replace(Shunit2ExprLine & "\n", ""),
                   StubShunit2.replace("  egrep ", "  grep "),
                   StubShunit2 & Shunit2XargsLine & "\n"]:
      let root = createTempDir("repro-shunit2-", "")
      try:
        check install(root, broken).code != 0
      finally:
        removeDir(root)

  test "declares its tools and the commands the framework runs":
    check registeredAuthoredNativeBuildDeps("shunit2Source") ==
      @Shunit2NativeBuildDeps
    check registeredRuntimeDeps("shunit2Source") == @Shunit2RuntimeDeps

  test "publishes the shunit2 file as the package's command":
    let artifacts = registeredArtifacts("shunit2Source")
    check artifacts.len == 1
    check artifacts[0].artifactName == "shunit2"
    check artifacts[0].kind == dakExecutable

  test "names each coreutils command, never the unrealized coreutils":
    # The catalog's `coreutils` identity declares no realization, so a
    # hermetic build (`--tool-provisioning=nix`) could not resolve it.
    for dep in registeredNativeBuildDeps("shunit2Source") &
        registeredRuntimeDeps("shunit2Source"):
      check not dep.startsWith("coreutils")

  test "each step fails, under the engine's `set -e`, when a command fails":
    # A failure early in an `&&` list does not stop a `set -e` script; each
    # step ends with `|| exit 1` so that it does.
    let codes = failsWhenOutIsAFile("shunit2Source")
    check codes.len == registeredShellActions("shunit2Source").len
    for code in codes:
      check code != 0
