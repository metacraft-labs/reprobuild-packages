## Contract tests for the `bats-core` source recipe: the pinned tag and
## digest, upstream's install script and its arguments, the declared build
## and runtime dependencies, and the default library path of the `bats` the
## recipe's own actions install.
##
## The install tests run the recipe's shell actions, with `$out` and
## `$extracted` substituted as the from-source providers substitute them,
## over a stub of upstream's tree: an `install.sh` that lays out `bin/bats`
## and `libexec/bats-core/bats` as upstream's does, a `bin/bats` that finds
## its tree from its resolved path as upstream's does, and a
## `libexec/bats-core/bats` holding upstream's library-path line, which
## prints the `BATS_LIB_PATH` it would search. Each `bats` runs with an
## environment holding only `PATH` and what the test adds.

import std/[os, sequtils, strtabs, strutils, tempfiles, unittest]

import repro_core/ambient_execution
import repro_project_dsl

import ../usr_tree_launcher
import ./repro

const
  StubInstall = """#!/usr/bin/env bash
set -e
PREFIX="${1%/}"
LIBDIR="${2:-lib}"
install -d -m 755 "$PREFIX/bin" "$PREFIX/libexec/bats-core" "$PREFIX/$LIBDIR"
install -m 755 bin/bats "$PREFIX/bin/bats"
install -m 755 libexec/bats-core/bats "$PREFIX/libexec/bats-core/bats"
"""
  StubBin = """#!/usr/bin/env bash
set -euo pipefail
BATS_PATH=$(readlink -f "${BASH_SOURCE[0]}")
export BATS_ROOT=${BATS_PATH%/*/*}
exec env BATS_ROOT="$BATS_ROOT" "$BATS_ROOT/libexec/bats-core/bats" "$@"
"""
  StubLibexecHead = """#!/usr/bin/env bash
set -e
BATS_LIBEXEC="$(
  cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")"
  pwd
)"
export BATS_LIBEXEC
"""
  StubLibexecTail = "printf 'BATS_LIB_PATH=[%s]\\n' \"$BATS_LIB_PATH\"\n"
  StubLibexec = StubLibexecHead & BatsCoreUpstreamLibPathLine & "\n" &
    StubLibexecTail

type Built = object
  ok: bool
  output: string
  prefix: string   ## `$out`

proc buildStub(root: string; libexec = StubLibexec): Built =
  ## Runs the recipe's shell actions over the stub tree, `$out` being
  ## `<root>/out`.
  let extracted = root / "source"
  result.prefix = root / "out"
  for (relative, content) in [("install.sh", StubInstall),
                              ("bin/bats", StubBin),
                              ("libexec/bats-core/bats", libexec)]:
    createDir(parentDir(extracted / relative))
    writeFile(extracted / relative, content)
    setFilePermissions(extracted / relative,
      {fpUserRead, fpUserWrite, fpUserExec, fpGroupRead, fpOthersRead})
  createDir(result.prefix)
  let shell = uncontrolledFindExe("sh")
  doAssert shell.len > 0, "sh is not on PATH"
  for action in registeredShellActions("batsCoreSource"):
    let script = dslPortSubstituteShellPlaceholders(
      action.command, "", extracted, result.prefix)
    # As the engine runs a step: `set -e; <step>; touch <stamp>`, where a
    # failure early in an `&&` list does not stop the script.
    let run = uncontrolledExecArgvEx([shell, "-c",
      "set -e; " & script & "; true"],
      workingDir = extracted)
    if run.exitCode != 0:
      result.output = run.output
      return
  result.ok = true

proc runBats(argv: openArray[string]; env: openArray[(string, string)] = [];
             workingDir = ""): tuple[output: string, code: int] =
  ## Runs `argv` with `PATH` and `env` only.
  var table = newStringTable(modeCaseSensitive)
  table["PATH"] = getEnv("PATH")
  for (key, value) in env:
    table[key] = value
  let run = uncontrolledExecArgvEx(argv, env = table,
    workingDir = workingDir)
  (run.output, run.exitCode)

proc libPathLine(tree: string): string =
  "BATS_LIB_PATH=[" & expandFilename(tree) / "lib" / "bats" & "]\n"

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
    check rows.len == 3
    check rows.allIt(it.packageName == "batsCoreSource")
    check rows.allIt(it.artifactName == "bats")
    # Run through `bash`, which is declared, rather than the `env bash`
    # shebang; prefix first, upstream's default base libdir second.
    check rows[0].command == "bash ./install.sh \"$out/usr\" lib"
    check rows[1].command == BatsCoreLibPathCommand
    check rows[2].command == writeUsrTreeLauncher("bats")

  test "runs from bin/bats, its staged copy and the install mirror":
    let root = createTempDir("repro-bats-", "")
    defer: removeDir(root)
    let built = buildStub(root)
    check built.ok
    let launcher = built.prefix / "bin" / "bats"
    check not symlinkExists(launcher)
    let direct = runBats([launcher])
    check direct.code == 0
    check direct.output == libPathLine(built.prefix / "usr")
    # The custom-shell convention copies `$out/bin/bats` to
    # `.repro/output/bats/bats` and `$out/usr` to `.repro/output/install/usr`.
    let output = root / "output"
    createDir(output / "bats")
    copyFileWithPermissions(launcher, output / "bats" / "bats")
    createDir(output / "install")
    copyDirWithPermissions(built.prefix / "usr", output / "install" / "usr")
    let mirror = output / "install" / "usr"
    for bats in [output / "bats" / "bats", mirror / "bin" / "bats"]:
      let run = runBats([bats])
      check run.code == 0
      check run.output == libPathLine(mirror)

  test "defaults BATS_LIB_PATH to the tree's own usr/lib/bats":
    let root = createTempDir("repro-bats-", "")
    defer: removeDir(root)
    let built = buildStub(root)
    check built.ok
    check built.output == ""
    let run = runBats([built.prefix / "usr" / "bin" / "bats"])
    check run.code == 0
    check run.output == libPathLine(built.prefix / "usr")
    # Never the host's directory, whether or not the host has one.
    check "[/usr/lib/bats]" notin run.output

  test "keeps a BATS_LIB_PATH the caller sets, even an empty one":
    let root = createTempDir("repro-bats-", "")
    defer: removeDir(root)
    let built = buildStub(root)
    check built.ok
    let bats = built.prefix / "usr" / "bin" / "bats"
    let given = runBats([bats], {"BATS_LIB_PATH": "/opt/a:/opt/b"})
    check given.code == 0
    check given.output == "BATS_LIB_PATH=[/opt/a:/opt/b]\n"
    let empty = runBats([bats], {"BATS_LIB_PATH": ""})
    check empty.code == 0
    check empty.output == "BATS_LIB_PATH=[]\n"

  test "finds the tree it resolves to, through a link from elsewhere":
    let root = createTempDir("repro-bats-", "")
    defer: removeDir(root)
    let built = buildStub(root)
    check built.ok
    createDir(root / "profile" / "bin")
    createDir(root / "profile" / "lib" / "bats")
    createSymlink(built.prefix / "usr" / "bin" / "bats",
      root / "profile" / "bin" / "bats")
    let run = runBats([root / "profile" / "bin" / "bats"],
      workingDir = root / "profile")
    check run.code == 0
    check run.output == libPathLine(built.prefix / "usr")

  test "exits 127 from a tree whose path holds a colon":
    let root = createTempDir("repro-bats-", "")
    defer: removeDir(root)
    let built = buildStub(root / "a:b")
    check built.ok
    let run = runBats([built.prefix / "usr" / "bin" / "bats"])
    check run.code == 127
    check run.output == ""

  test "exits 127 from a tree whose path holds a newline":
    let root = createTempDir("repro-bats-", "")
    defer: removeDir(root)
    let built = buildStub(root / "a\nb")
    check built.ok
    let run = runBats([built.prefix / "usr" / "bin" / "bats"])
    check run.code == 127
    check run.output == ""

  test "fails the build unless upstream's line occurs exactly once":
    for libexec in [StubLibexecHead & StubLibexecTail,
                    StubLibexecHead & BatsCoreUpstreamLibPathLine & "\n" &
                      BatsCoreUpstreamLibPathLine & "\n" & StubLibexecTail]:
      let root = createTempDir("repro-bats-", "")
      try:
        let built = buildStub(root, libexec)
        check not built.ok
        # The installed file is left as upstream wrote it.
        check readFile(built.prefix / "usr" / "libexec" / "bats-core" /
          "bats") == libexec
      finally:
        removeDir(root)

  test "declares bash, install and the launcher and library-path tools":
    check registeredAuthoredNativeBuildDeps("batsCoreSource") ==
      @["bash", "install-file", "mkdir", "rm", "chmod", "mv", "awk"]
    for dep in registeredNativeBuildDeps("batsCoreSource"):
      # No build system drives this package.
      for absent in ["make", "cmake", "meson", "cargo", "gcc"]:
        check not dep.startsWith(absent)

  test "depends at run time on what the scripts always run":
    check registeredRuntimeDeps("batsCoreSource") == @[
      "bash >=3.2", "basename", "cat", "cut", "dirname", "env", "find",
      "grep", "ln", "mkdir", "mktemp", "readlink", "rm", "sort", "touch"]
    # `bats` refuses to run under a Bash older than 3.2.
    check "bash >=3.2" in registeredRuntimeDeps("batsCoreSource")

  test "publishes the bats command":
    let artifacts = registeredArtifacts("batsCoreSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "batsCoreSource"
    check artifacts[0].artifactName == "bats"
    check artifacts[0].kind == dakExecutable

  test "names each coreutils command, never the unrealized coreutils":
    # The catalog's `coreutils` identity declares no realization, so a
    # hermetic build (`--tool-provisioning=nix`) could not resolve it.
    for dep in registeredNativeBuildDeps("batsCoreSource") &
        registeredRuntimeDeps("batsCoreSource"):
      check not dep.startsWith("coreutils")
