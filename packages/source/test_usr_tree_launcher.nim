## Tests for `usr_tree_launcher`: the launcher the shell action writes, run
## from the places the build and its consumers reach it, beside a stand-in
## for the real command that reports how it was started. Each run has an
## environment holding only `PATH`.

import std/[os, strtabs, strutils, tempfiles, unittest]

import repro_core/ambient_execution
import repro_project_dsl

import ./usr_tree_launcher

const Command = "demo-tool"

proc writeExecutable(path, content: string) =
  createDir(parentDir(path))
  writeFile(path, content)
  setFilePermissions(path, {fpUserRead, fpUserWrite, fpUserExec,
    fpGroupRead, fpOthersRead})

proc writeTarget(tree: string) =
  ## A stand-in for `<tree>/usr/bin/demo-tool`: prints its own path and its
  ## arguments.
  writeExecutable(tree / "usr" / "bin" / Command,
    "#!/bin/sh\nprintf 'ran %s' \"$0\"; printf ' [%s]' \"$@\"; echo\n")

proc writeLauncher(prefix: string): bool =
  ## Runs the action that writes `<prefix>/bin/demo-tool`, as the
  ## from-source providers run it.
  let shell = uncontrolledFindExe("sh")
  doAssert shell.len > 0, "sh is not on PATH"
  let script = dslPortSubstituteShellPlaceholders(
    writeUsrTreeLauncher(Command), "", prefix, prefix)
  createDir(prefix)
  # As the engine runs a step: `set -e; <step>; touch <stamp>`, where a
  # failure early in an `&&` list does not stop the script.
  uncontrolledExecArgvEx([shell, "-c",
      "set -e; " & script & "; true"],
    workingDir = prefix).exitCode == 0

proc run(argv: openArray[string]; workingDir = ""): (string, int) =
  ## The output and exit status of `argv`.
  var env = newStringTable(modeCaseSensitive)
  env["PATH"] = getEnv("PATH")
  let execution = uncontrolledExecArgvEx(argv, env = env,
    workingDir = workingDir)
  (execution.output, execution.exitCode)

proc ran(path: string): string =
  "ran " & expandFilename(path) & " [a b] [c]\n"

suite "usr tree launcher":
  test "the lines hold no single quote, so the action can quote them":
    for line in usrTreeLauncherLines(Command):
      check '\'' notin line

  test "as <root>/bin/<command>, runs <root>/usr/bin/<command>":
    let root = createTempDir("repro-launcher-", "")
    defer: removeDir(root)
    let prefix = root / "out"
    check writeLauncher(prefix)
    writeTarget(prefix)
    check fileExists(prefix / "bin" / Command)
    check not symlinkExists(prefix / "bin" / Command)
    check run([prefix / "bin" / Command, "a b", "c"]) ==
      (ran(prefix / "usr" / "bin" / Command), 0)

  test "through a link from a profile, runs its own tree's command":
    let root = createTempDir("repro-launcher-", "")
    defer: removeDir(root)
    let prefix = root / "out"
    check writeLauncher(prefix)
    writeTarget(prefix)
    createDir(root / "profile" / "bin")
    createSymlink(".." / ".." / "out" / "bin" / Command,
      root / "profile" / "bin" / Command)
    # A command of the same name beside the link is not the one run.
    writeTarget(root / "profile")
    check run([root / "profile" / "bin" / Command, "a b", "c"]) ==
      (ran(prefix / "usr" / "bin" / Command), 0)

  test "as the staged copy, runs the install mirror beside it":
    let root = createTempDir("repro-launcher-", "")
    defer: removeDir(root)
    let prefix = root / "out"
    check writeLauncher(prefix)
    # `.repro/output/<command>/<command>` and `.repro/output/install/usr`.
    let output = root / "output"
    createDir(output / Command)
    copyFileWithPermissions(prefix / "bin" / Command,
      output / Command / Command)
    writeTarget(output / "install")
    check run([output / Command / Command, "a b", "c"]) ==
      (ran(output / "install" / "usr" / "bin" / Command), 0)

  test "as the staged copy of a --target build, runs that build's mirror":
    let root = createTempDir("repro-launcher-", "")
    defer: removeDir(root)
    let prefix = root / "out"
    check writeLauncher(prefix)
    # `.repro/output/<command>@<triple>/<command>` and
    # `.repro/output/install@<triple>/usr`; a native mirror beside them is
    # not the one run.
    let output = root / "output"
    let triple = "armv7-unknown-linux-gnueabihf"
    createDir(output / (Command & "@" & triple))
    copyFileWithPermissions(prefix / "bin" / Command,
      output / (Command & "@" & triple) / Command)
    writeTarget(output / ("install@" & triple))
    writeTarget(output / "install")
    check run([output / (Command & "@" & triple) / Command, "a b", "c"]) ==
      (ran(output / ("install@" & triple) / "usr" / "bin" / Command), 0)

  test "exits 127 for a staged copy whose triple is not a plain name":
    let root = createTempDir("repro-launcher-", "")
    defer: removeDir(root)
    let prefix = root / "out"
    check writeLauncher(prefix)
    let output = root / "output"
    for triple in ["", "x y", "a$b"]:
      createDir(output / (Command & "@" & triple))
      copyFileWithPermissions(prefix / "bin" / Command,
        output / (Command & "@" & triple) / Command)
      writeTarget(output / ("install@" & triple))
      check run([output / (Command & "@" & triple) / Command]) == ("", 127)

  test "exits 127 when started by a name without a slash":
    let root = createTempDir("repro-launcher-", "")
    defer: removeDir(root)
    let prefix = root / "out"
    check writeLauncher(prefix)
    writeTarget(prefix)
    check run(["sh", Command], workingDir = prefix / "bin") == ("", 127)

  test "exits 127 when it does not resolve to either place":
    let root = createTempDir("repro-launcher-", "")
    defer: removeDir(root)
    let prefix = root / "out"
    check writeLauncher(prefix)
    writeTarget(prefix)
    writeTarget(root / "elsewhere")
    copyFileWithPermissions(prefix / "bin" / Command,
      root / "elsewhere" / "renamed")
    check run([root / "elsewhere" / "renamed"]) == ("", 127)

  test "exits 127 when the root holds a colon":
    let root = createTempDir("repro-launcher-", "")
    defer: removeDir(root)
    let prefix = root / "a:b"
    check writeLauncher(prefix)
    writeTarget(prefix)
    check run([prefix / "bin" / Command]) == ("", 127)

  test "exits 127 when the root holds a newline":
    let root = createTempDir("repro-launcher-", "")
    defer: removeDir(root)
    let prefix = root / "a\nb"
    check writeLauncher(prefix)
    writeTarget(prefix)
    check run([prefix / "bin" / Command]) == ("", 127)

  test "exits 127 when the command is missing or is the launcher":
    let root = createTempDir("repro-launcher-", "")
    defer: removeDir(root)
    let prefix = root / "out"
    check writeLauncher(prefix)
    check run([prefix / "bin" / Command]) == ("", 127)
    createDir(prefix / "usr" / "bin")
    createSymlink(prefix / "bin" / Command, prefix / "usr" / "bin" / Command)
    check run([prefix / "bin" / Command]) == ("", 127)

  test "fails the step when it cannot write the launcher":
    let root = createTempDir("repro-launcher-", "")
    defer: removeDir(root)
    let prefix = root / "out"
    createDir(prefix)
    # `bin` is a file, so `mkdir -p` fails before the launcher is written.
    writeFile(prefix / "bin", "")
    check not writeLauncher(prefix)

  test "replaces whatever the build left at bin/<command>":
    let root = createTempDir("repro-launcher-", "")
    defer: removeDir(root)
    let prefix = root / "out"
    createDir(prefix / "bin")
    createSymlink(".." / "usr" / "bin" / Command, prefix / "bin" / Command)
    check writeLauncher(prefix)
    writeTarget(prefix)
    check not symlinkExists(prefix / "bin" / Command)
    check readFile(prefix / "bin" / Command) ==
      usrTreeLauncherLines(Command).join("\n") & "\n"
