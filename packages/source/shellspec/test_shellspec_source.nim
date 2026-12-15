## Contract tests for the `shellspec` source recipe: the pinned tag and
## digest, upstream's `make install` and its one knob, and the declared
## dependencies.

import std/[os, sequtils, strtabs, strutils, tempfiles, unittest]

import repro_core/ambient_execution
import repro_project_dsl

import ../usr_tree_launcher
import ./repro

const
  UpstreamStub = """#!/bin/sh

# Do not use symlink to support file system that symlink not available
exec "${0%/*}/../lib/shellspec/shellspec" "$@"
"""
    ## `stub/shellspec` of the 0.28.1 tag, which `make install` installs as
    ## `bin/shellspec`.
  StubMain = "#!/bin/sh\nprintf 'shellspec %s' \"$0\"; " &
    "printf ' [%s]' \"$@\"; echo\n"
    ## A stand-in for `lib/shellspec/shellspec`: prints its path and its
    ## arguments.

proc writeExecutable(path, content: string) =
  createDir(parentDir(path))
  writeFile(path, content)
  setFilePermissions(path, {fpUserRead, fpUserWrite, fpUserExec,
    fpGroupRead, fpOthersRead})

proc install(prefix: string): bool =
  ## Lays out what `make install PREFIX=$out/usr` installs that the launcher
  ## reaches, then runs the recipe's other actions as the from-source
  ## providers run them.
  writeExecutable(prefix / "usr" / "bin" / "shellspec", UpstreamStub)
  writeExecutable(prefix / "usr" / "lib" / "shellspec" / "shellspec",
    StubMain)
  let shell = uncontrolledFindExe("sh")
  doAssert shell.len > 0, "sh is not on PATH"
  for action in registeredShellActions("shellspecSource"):
    if action.command.startsWith("make install"):
      continue
    let script = dslPortSubstituteShellPlaceholders(
      action.command, "", prefix, prefix)
    # As the engine runs a step: `set -e; <step>; touch <stamp>`, where a
    # failure early in an `&&` list does not stop the script.
    if uncontrolledExecArgvEx([shell, "-c",
      "set -e; " & script & "; true"],
        workingDir = prefix).exitCode != 0:
      return false
  true

proc runShellspec(path: string): tuple[output: string, code: int] =
  var env = newStringTable(modeCaseSensitive)
  env["PATH"] = getEnv("PATH")
  let run = uncontrolledExecArgvEx([path, "--version", "a b"], env = env)
  (run.output, run.exitCode)

proc ranFrom(tree: string): string =
  ## What the stand-in prints when upstream's stub in `<tree>/bin` runs it.
  ## Spelled out, as `/` would fold the stub's `bin/..`.
  "shellspec " & expandFilename(tree) &
    "/bin/../lib/shellspec/shellspec [--version] [a b]\n"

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
    check rows[1].command == writeUsrTreeLauncher("shellspec")
    # The launcher reaches `../lib/shellspec`, so LIBDIR is never moved.
    for row in rows:
      check "LIBDIR" notin row.command
      check "BINDIR" notin row.command

  test "declares make, find and install for the install target":
    check registeredAuthoredNativeBuildDeps("shellspecSource") ==
      @ShellspecNativeBuildDeps
    check registeredRuntimeDeps("shellspecSource") == @ShellspecRuntimeDeps
    # What a run with only the declared commands on PATH needed beyond the
    # stub's `sh`: `--shell bash`, and the runner's own steps.
    let runtime = registeredRuntimeDeps("shellspecSource")
    check "bash" in runtime
    check "cat" in runtime
    check "mv" in runtime
    check "env" in runtime
    check "find" in runtime

  test "publishes the shellspec command":
    let artifacts = registeredArtifacts("shellspecSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "shellspec"
    check artifacts[0].kind == dakExecutable

  test "runs from bin/shellspec, its staged copy and the install mirror":
    let root = createTempDir("repro-shellspec-", "")
    defer: removeDir(root)
    let prefix = root / "out"
    check install(prefix)
    let launcher = prefix / "bin" / "shellspec"
    check not symlinkExists(launcher)
    let direct = runShellspec(launcher)
    check direct.code == 0
    check direct.output == ranFrom(prefix / "usr")
    # The custom-shell convention copies `$out/bin/shellspec` to
    # `.repro/output/shellspec/shellspec` and `$out/usr` to
    # `.repro/output/install/usr`.
    let output = root / "output"
    createDir(output / "shellspec")
    copyFileWithPermissions(launcher, output / "shellspec" / "shellspec")
    createDir(output / "install")
    copyDirWithPermissions(prefix / "usr", output / "install" / "usr")
    let mirror = output / "install" / "usr"
    for shellspec in [output / "shellspec" / "shellspec",
                      mirror / "bin" / "shellspec"]:
      let run = runShellspec(shellspec)
      check run.code == 0
      check run.output == ranFrom(mirror)

  test "a link to bin/shellspec from a profile runs the tree's own copy":
    let root = createTempDir("repro-shellspec-", "")
    defer: removeDir(root)
    let prefix = root / "out"
    check install(prefix)
    createDir(root / "profile" / "bin")
    createSymlink(prefix / "bin" / "shellspec",
      root / "profile" / "bin" / "shellspec")
    let run = runShellspec(root / "profile" / "bin" / "shellspec")
    check run.code == 0
    check run.output == ranFrom(prefix / "usr")

  test "names each coreutils command, never the unrealized coreutils":
    # The catalog's `coreutils` identity declares no realization, so a
    # hermetic build (`--tool-provisioning=nix`) could not resolve it.
    for dep in registeredNativeBuildDeps("shellspecSource") &
        registeredRuntimeDeps("shellspecSource"):
      check not dep.startsWith("coreutils")
