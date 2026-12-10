## Interface and graph-shape tests for the getmail6 source recipe, and a
## version check of a present build output.

import std/[os, sequtils, strutils, unittest]

import repro_core/ambient_execution
import repro_test_support/reasoned_skip

import repro_project_dsl

import ./repro

suite "getmail6Source source recipe":
  test "pins the PyPI source distribution":
    let spec = registeredFetchSpec("getmail6Source")
    check spec.url == Getmail6SourceUrl
    check spec.url == "https://files.pythonhosted.org/packages/source/g/" &
      "getmail6/getmail6-6.21.4.tar.gz"
    check spec.hashHex == Getmail6SourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("getmail6Source")
    check versions.len == 1
    check versions[0].version == Getmail6Version
    check versions[0].sourceRevision == "v6.21.04"
    check versions[0].sourceUrl == Getmail6SourceUrl
    check versions[0].sourceRepository == Getmail6SourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("getmail6Source") ==
      @Getmail6NativeBuildDeps
    check registeredBuildDeps("getmail6Source").len == 0
    check registeredRuntimeDeps("getmail6Source") == @Getmail6RuntimeDeps

  test "publishes every upstream script":
    let artifacts = registeredArtifacts("getmail6Source")
    check artifacts.mapIt(it.artifactName) == @Getmail6Executables
    for artifact in artifacts:
      check artifact.packageName == "getmail6Source"
      check artifact.kind == dakExecutable

  test "install actions copy the application and write launchers":
    let rows = registeredShellActions("getmail6Source")
    check rows.len == 7
    for index, row in rows:
      check row.packageName == "getmail6Source"
      check row.artifactName == "getmail"
      check row.id == "getmail6Source-getmail-" & $(index + 1)
    check rows[1].command.contains("$extracted/getmailcore ")
    for script in Getmail6PythonScripts:
      check rows[1].command.contains("$extracted/" & script & " ")
      check rows[2].command.contains(" " & script & " ") or
        rows[2].command.contains(" " & script & ";")
    check rows[2].command.contains("GETMAIL_BIN_DIR=${0%%/*}")
    check rows[2].command.contains("exec python3 ")
    check not rows[2].command.contains("PYTHONPATH")
    check rows[3].command == "cp $extracted/getmails $out/bin/getmails"
    for name in Getmail6Executables:
      check rows[4].command.contains("$out/bin/" & name)
    check rows[5].command.endsWith("$out/share/man/man1/")
    check rows[6].command.endsWith("$out/share/doc/getmail/")
    for row in rows:
      check "setup.py" notin row.command

suite "getmail6 build output":
  test "a present build output reports the pinned version":
    let getmail = currentSourcePath.parentDir / ".repro" / "output" /
      "install" / "usr" / "bin" / "getmail"
    if not fileExists(getmail):
      skip("no build output in this checkout; run `repro build " &
        "packages/source/getmail6` first")
    else:
      let version = uncontrolledExecCmdEx(quoteShell(getmail) & " --version")
      check version.exitCode == 0
      check version.output.strip == "getmail 6.21.04"
